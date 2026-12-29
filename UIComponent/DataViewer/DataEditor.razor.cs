using Caspian.Common;
using System.Reflection;
using Microsoft.JSInterop;
using Caspian.Common.Service;
using System.Linq.Expressions;
using System.Linq.Dynamic.Core;
using Caspian.Common.Extension;
using FluentValidation.Results;
using Microsoft.AspNetCore.Components;
using System.Runtime.CompilerServices;
using Microsoft.AspNetCore.Components.Forms;
using Microsoft.Extensions.DependencyInjection;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.UI
{
    public partial class DataEditor<TEntity> : ComponentBase where TEntity : class
    {
        protected RowData<TEntity> insertedEntity;
        protected EditContext EditContext;
        protected TEntity selectedEntity;
        protected EditContext InsertContext;
        protected CaspianContainer insertContainer;
        protected Type serviceType;
        protected CaspianValidationValidator<TEntity> validator;
        protected CaspianContainer updateContainer;
        protected bool insertContainerHoldHasFocus;
        protected bool shouldSetFocus;
        protected bool disableInsertIcon;
        protected TEntity shadowEntity;
        protected IDictionary<string, LambdaExpression> expressionList;
        protected IDictionary<string, object> tableAttrs;


        [Inject]
        internal FormAppState FormAppState { get; set; }

        protected override void OnInitialized()
        {
            GuId = Guid.NewGuid().ToString();
            tableAttrs = new Dictionary<string, object>();
            DataView.SetDataEditor(this);
            var type = typeof(IBaseService<TEntity>);
            using var scope = ServiceScopeFactory.CreateScope();
            scope.SetUserId(PageData);
            serviceType = scope.ServiceProvider.GetService(type)?.GetType();
            if (serviceType == null)
                throw new CaspianException($"Service of type {type} not implemented");
            base.OnInitialized();
        }

        protected override void OnParametersSet()
        {
            tableAttrs["cellpadding"] = "0";
            tableAttrs["cellspacing"] = "0";
            if (DataView is DataGrid<TEntity> grid && grid.TableWidth.HasValue)
                tableAttrs["style"] = "width:" + grid.TableWidth + "px";
            base.OnParametersSet();
        }

        internal async Task ReadyToInsert()
        {
            if (Inline)
            {
                if (AutoHide)
                {
                    insertedEntity = null;
                    InsertContext = null;
                }
                else
                {
                    await insertContainer.ResetAsync();
                    if (insertedEntity == null)
                    {
                        insertedEntity = new RowData<TEntity>();
                        insertedEntity.UpsertMode = UpsertMode.Insert;
                    }
                    insertedEntity.Data = Activator.CreateInstance<TEntity>();
                    if (DataView.DetailsService.MasterId > 0)
                        typeof(TEntity).GetForeignKey(BatchService.MasterType).SetValue(insertedEntity.Data, DataView.DetailsService.MasterId);
                    InsertContext = new EditContext(insertedEntity.Data);
                }
            }
        }

        public async Task OpenForInsert(TEntity entity) => await CreateInsert(entity);

        public async Task InsertAsync(TEntity entity)
        {
            BatchService.UpdateDetailsByChangedEntity(entity, ChangeType.Added);
            await UpdateEntityForForeignKey(entity);
            var index = DataView.DetailsService.Details.ToList().IndexOf(entity);
            await DataView.UpdateGridAfterDetailsUpsert(index);
            if (OnChanged.HasDelegate)
            {
                var change = new ChangedEntity<TEntity>()
                {
                    ChangeType = ChangeType.Added,
                    Entity = entity
                };
                await OnChanged.InvokeAsync(change);
            }
        }

        /// <summary>
        /// بعد از ثبت Detail در Master-Details فرمها براساس Expression ستونهای گرید اگر داده هایی از جداول دیگر در گرید استفاده شده باشند این داده ها باید واکشی شوند
        /// </summary>
        /// <param name="entity"></param>
        /// <returns></returns>
        async Task UpdateEntityForForeignKey(TEntity entity)
        {
            var type = typeof(TEntity);
            foreach (var info in type.GetProperties())
            {
                var attr = info.GetCustomAttribute<ForeignKeyAttribute>();
                if (attr != null)
                {
                    var foreignKeyInfo = type.GetProperty(attr.Name);
                    var value = foreignKeyInfo.GetValue(entity);
                    if (value?.Equals(0) == false)
                    {
                        if (expressionList?.ContainsKey(info.Name) == true)
                        {
                            var selectExpr = expressionList[info.Name];
                            var query = GetQueryForType(info.PropertyType, value);
                            var list = await query.Select(selectExpr).ToDynamicListAsync();
                            var result = list.SingleOrDefault();
                            var foreignKeyValue = Activator.CreateInstance(info.PropertyType);
                            foreach (PropertyInfo info1 in result.GetType().GetProperties())
                                if (info1.IsCollectible)
                                    IQueryableExtension.UpdateEntity(foreignKeyValue, info1.Name, info1.GetValue(result));
                            info.SetValue(entity, foreignKeyValue);
                        }
                    }
                }
            }
        }

        public async Task ValidateAndUpsert(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Edit)
            {
                if (OnUpsertAsync != null && !await DataView.OnUpsertAsync(EditContext.Model as TEntity))
                    return;
                disableInsertIcon = false;
                FormAppState.AllControlsIsValid = true;
                //FormAppState.Control = null;
                FormAppState.ErrorMessage = null;
                EditContext.Validate();
                EditContext.Properties.TryGetValue("AsyncValidationTask", out var asyncValidationTask);
                var result = await (Task<ValidationResult>)asyncValidationTask;
                if (result.IsValid)
                {
                    if (OnChanged.HasDelegate)
                    {
                        var change = new ChangedEntity<TEntity>();
                        change.Entity = selectedEntity;
                        change.ChangeType = ChangeType.Updated;
                        await OnChanged.InvokeAsync(change);
                    }
                    if (DataView.DetailsService.Details == null)
                    {
                        using var scope = ServiceScopeFactory.CreateScope();
                        var service = scope.GetService<BaseService<TEntity>>();
                        await service.UpdateAsync(selectedEntity);
                        await service.SaveChangesAsync();
                        await DataView.ReloadAsync();
                    }
                    else
                        await UpdateAsync(EditContext.Model as TEntity);
                    selectedEntity = null;
                    if (DataView.OnSave.HasDelegate)
                        await DataView.OnSave.InvokeAsync();

                }
            }
            else
            {
                if (OnUpsertAsync != null && !await DataView.OnUpsertAsync(InsertContext.Model as TEntity))
                    return;
                FormAppState.AllControlsIsValid = true;
                FormAppState.ErrorMessage = null;
                //FormAppState.Control = null;
                var qqq = InsertContext == validator.EditContext;

                InsertContext.Validate();
                InsertContext.Properties.TryGetValue("AsyncValidationTask", out var asyncValidationTask);
                var result = await (Task<ValidationResult>)asyncValidationTask;
                if (result.IsValid)
                {
                    var newEntity = Activator.CreateInstance<TEntity>();
                    foreach (var info in typeof(TEntity).GetProperties())
                    {
                        var type = info.PropertyType;
                        if (type.IsValueType || type.IsNullableType() || type == typeof(string))
                            info.SetValue(newEntity, info.GetValue(insertedEntity.Data));
                    }
                    await DataView.Editor.InsertAsync(newEntity);
                    await ReadyToInsert();
                    if (DataView.OnSave.HasDelegate)
                        await DataView.OnSave.InvokeAsync();
                }
                else
                {
                    if (FormAppState.AllControlsIsValid)
                        FormAppState.ErrorMessage = result.Errors.First().ErrorMessage;
                }
            }
            StateHasChanged();
            await DataView.FocusInsertButtonAsync();
        }

        public async Task UpdateAsync(TEntity entity)
        {
            BatchService.UpdateDetailsByChangedEntity(entity, ChangeType.Updated);
            await UpdateEntityForForeignKey(entity);

            foreach (var detail in BatchService.Details)
            {
                if (detail == entity)
                {
                    var index = BatchService.Details.ToList().IndexOf(detail);
                    await DataView.UpdateGridAfterDetailsUpsert(index);
                    if (OnChanged.HasDelegate)
                    {
                        var change = new ChangedEntity<TEntity>()
                        {
                            Entity = entity,
                            ChangeType = ChangeType.Updated,
                        };
                        await OnChanged.InvokeAsync();
                    }
                    break;
                }
            }
        }

        public async Task CancelUpsert(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Edit)
            {
                disableInsertIcon = false;
                RollBackEntity();
                selectedEntity = null;
                EditContext = null;
                if (DataView.Batch && !AutoHide)
                    InsertContext = new EditContext(insertedEntity.Data);
            }
            else
                await ReadyToInsert();
            if (DataView.OnCancel.HasDelegate)
                await DataView.OnCancel.InvokeAsync(upsertMode);

            StateHasChanged();
        }

        protected internal void ManageExpressionForUpsert(IList<MemberExpression> list)
        {
            //deletedEntities = new List<TEntity>();
            expressionList = new Dictionary<string, LambdaExpression>();
            var dic = new Dictionary<string, IList<MemberExpression>>();
            foreach (var expression in list)
            {
                var str = expression.ToString();
                var index = str.IndexOf('.');
                str = str.Substring(index + 1);
                var type = typeof(TEntity);
                var array = str.Split('.');
                if (array.Length > 1)
                {
                    var info = type.GetProperty(array[0]);
                    var attr = info.GetCustomAttributes<ForeignKeyAttribute>();
                    if (attr != null)
                    {
                        var item = dic.SingleOrDefault(t => t.Key == array[0]);
                        if (item.Key == null)
                        {
                            var tempList = new List<MemberExpression>
                            {
                                expression
                            };
                            dic.Add(array[0], tempList.ToList());
                        }
                        else
                            item.Value.Add(expression);
                    }
                }
            }
            foreach (var item in dic)
            {
                var type = typeof(TEntity).GetProperty(item.Key).PropertyType;
                var param = Expression.Parameter(type, "t");
                var exprList = new List<MemberExpression>();
                foreach (var expr in item.Value)
                {
                    var str = expr.ToString();
                    str = str.Substring(str.IndexOf('.') + 1);
                    str = str.Substring(str.IndexOf('.') + 1);
                    var newExpr = param.CreateMemberExpresion(str);
                    exprList.Add(newExpr);
                }
                var lambda = param.CreateLambdaExtension(exprList, false);
                expressionList.Add(item.Key, lambda);
            }
        }

        public void SetSelectedEntity(TEntity entity)
        {
            disableInsertIcon = true;
            RollBackEntity();
            selectedEntity = entity;//.CreateNewEntity();
            EditContext = new EditContext(selectedEntity);
            shouldSetFocus = true;
            shadowEntity = entity.CreateNewEntity();
            StateHasChanged();
        }

        internal void CancelInternalUpdate()
        {
            InsertContext = null;
            disableInsertIcon = false;
            RollBackEntity();
            selectedEntity = null;
            EditContext = null;
            if (Batch)
            {
                if (AutoHide)
                    insertedEntity = null;
                else if (insertedEntity != null)
                    InsertContext = new EditContext(insertedEntity.Data);
            }
        }

        internal async Task CreateInsert(TEntity entity = default)
        {
            if (!disableInsertIcon)
            {
                insertedEntity = new RowData<TEntity>();
                insertedEntity.UpsertMode = UpsertMode.Insert;
                insertedEntity.Data = entity ?? Activator.CreateInstance<TEntity>();
                if (DataView.DetailsService.MasterId > 0)
                    typeof(TEntity).GetForeignKey(BatchService.MasterType).SetValue(insertedEntity.Data, DataView.DetailsService.MasterId);
                if (OnOpen.HasDelegate)
                    await OnOpen.InvokeAsync(insertedEntity.Data);
                InsertContext = new EditContext(insertedEntity.Data);
                insertContainerHoldHasFocus = AutoHide;
                StateHasChanged();
            }
        }

        protected override async Task OnInitializedAsync()
        {
            if (!AutoHide && Inline)
                await CreateInsert();
            await base.OnInitializedAsync();
        }

        protected void RollBackEntity()
        {
            if (shadowEntity != null && selectedEntity != null)
            {
                selectedEntity.FullCopy(shadowEntity);
                shadowEntity = null;
            }
        }

        protected IQueryable GetQueryForType(Type type, object value)
        {
            var serviceType = typeof(IBaseService<>).MakeGenericType(type);
            var service = ServiceScopeFactory.CreateScope().ServiceProvider.GetService(serviceType) as IBaseService;
            var query = service.GetAllRecords();
            var param = Expression.Parameter(type, "t");
            Expression expr = Expression.Property(param, type.GetPrimaryKey());
            expr = Expression.Equal(expr, Expression.Constant(value));
            var lambda = Expression.Lambda(expr, param);
            return query.Where(lambda);
        }

        protected IQueryable GetQueryForType(Type type, object[] value)
        {
            var serviceType = typeof(IBaseService<>).MakeGenericType(type);
            var service = ServiceScopeFactory.CreateScope().ServiceProvider.GetService(serviceType) as IBaseService;
            var query = service.GetAllRecords();
            var param = Expression.Parameter(type, "t");
            Expression expr = Expression.Property(param, type.GetPrimaryKey());
            expr = Expression.Equal(expr, Expression.Constant(value));
            var lambda = Expression.Lambda(expr, param);
            return query.Where(lambda);
        }

        /// <summary>
        /// Get the Entities added to source
        /// </summary>
        /// <returns></returns>
        public IList<TEntity> GetInsertedEntities()
        {
            var list = new List<TEntity>();
            var pKey = typeof(TEntity).GetPrimaryKey();
            foreach (var item in BatchService.Details)
            {
                var id = pKey.GetValue(item);
                if (id.Equals(0))
                    list.Add(item.CreateNewSimpleEntity());
            }
            return list;
        }

        public IList<TEntity> GetDeletedEntities()
        {
            var list = new List<TEntity>();
            foreach (var item in DataView.DetailsService.ChangedEntities.Where(t => t.ChangeType == ChangeType.Deleted).Select(t => t.Entity))
                list.Add(item.CreateNewSimpleEntity());
            return list;
        }

        public async Task<bool> RemoveAsync(TEntity entity)
        {
            var pKey = typeof(TEntity).GetPrimaryKey();
            var id = Convert.ToInt32(pKey.GetValue(entity));
            using var scope = ServiceScopeFactory.CreateScope();
            var service = scope.ServiceProvider.GetService(typeof(IBaseService<TEntity>)) as BaseService<TEntity>;
            if (BatchService?.ThirdLevelProperty != null)
            {
                throw new InvalidOperationException("");
                //service..DetailPropertiesInfo.Add(BatchService.ThirdLevelProperty);
            }
            var result = await service.ValidateRemoveAsync(entity);
            if (result.IsValid)
            {
                var index = 1;
                foreach (var item in BatchService.Details)
                {
                    if (item == entity)
                        break;
                    index++;
                }

                BatchService.UpdateDetailsByChangedEntity(entity, ChangeType.Deleted);
                await DataView.UpdateGridAfterDetailsUpsert(index);
                foreach (var item in DataView.DetailsService.ChangedEntities)
                {
                    var newId = Convert.ToInt32(pKey.GetValue(item.Entity));
                    if (newId == id)
                    {
                        DataView.DetailsService.ChangedEntities.Remove(item);
                        break;
                    }
                }
                if (id > 0)
                {
                    var entityChange = new ChangedEntity<TEntity>() { Entity = entity, ChangeType = ChangeType.Deleted };
                    DataView.DetailsService.ChangedEntities.Add(entityChange);
                    //deletedEntities.Add(entity);
                    if (OnChanged.HasDelegate)
                        await OnChanged.InvokeAsync(entityChange);
                }

            }
            else
                await jsRuntime.InvokeVoidAsync("caspian.common.showMessage", result.Errors.First().ErrorMessage);
            StateHasChanged();
            return result.IsValid;
        }

        public async Task UpdateEntityAsync()
        {
            var context = EditContext ?? InsertContext;

            if (context?.Model != null)
            {
                var model = context.Model as TEntity;
                foreach (var info in typeof(TEntity).GetProperties()) /// info: For example "Customer" Property in "Order" type
                {
                    var attr = info.GetCustomAttribute<ForeignKeyAttribute>();
                    if (attr != null)
                    {
                        var fKeyId = typeof(TEntity).GetProperty(attr.Name);///For example "CustomerId" property in "Order" type 
                        var id = fKeyId.GetValue(model);    /// The value of "CustomerId"
                        if (id != null && !id.Equals(0))    /// If CustomerId is not null and is not 0
                        {
                            if (expressionList.ContainsKey(info.Name))
                            {
                                var value = info.GetValue(model); /// The value of "Customer" property in "Order" 
                                                                  ///If "Customer" value is null or value of 
                                                                  ///"Id" (Primary Key) in "Customer" type is not equal by "CustomerId" (Foreign Key) in "Order"
                                if (value == null || info.PropertyType.GetPrimaryKey().GetValue(value) != id)
                                {
                                    var query = GetQueryForType(info.PropertyType, id);
                                    var selectExpr = expressionList[info.Name];
                                    var list = await query.Select(selectExpr).ToDynamicListAsync();
                                    var result = list.SingleOrDefault();
                                    value = Activator.CreateInstance(info.PropertyType);
                                    info.SetValue(model, value);
                                    foreach (var item in list)
                                    {
                                        foreach (PropertyInfo property in item.GetType().GetProperties())
                                        {
                                            var info1 = info;
                                            foreach (var section in property.Name.Split('.'))
                                            {
                                                info1 = info1.PropertyType.GetProperty(section);
                                                if (info1.GetCustomAttribute<ForeignKeyAttribute>() == null)
                                                {
                                                    var value1 = property.GetValue(result);
                                                    info1.SetValue(value, value1);
                                                }
                                                else
                                                {
                                                    if (info1.GetValue(value) == null)
                                                    {
                                                        var newValue = Activator.CreateInstance(info1.PropertyType);
                                                        info1.SetValue(value, newValue);
                                                        value = newValue;
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        internal EventCallback<TEntity> OnInternalUpsert { get; set; }

        internal EventCallback<TEntity> OnInternalDelete { get; set; }

        [Parameter]
        public EventCallback<TEntity> OnOpen { get; set; }

        /// <summary>
        /// On Delete Button Clicked(both simple & Master-Details state)
        /// </summary>
        [Parameter]
        public Func<TEntity, Task<bool>> OnDelete { get; set; }

        /// <summary>
        /// Return entities in batch state
        /// </summary>
        /// <returns></returns>
        public IEnumerable<TEntity> GetBatchEntities()
        {
            return BatchService.Details;
        }

        [Inject]
        internal IServiceScopeFactory ServiceScopeFactory { get; set; }

        /// <summary>
        ///In master-details raise after any change on Data View list (add, update & delete)
        /// </summary>
        [Parameter]
        public EventCallback<ChangedEntity<TEntity>> OnChanged { get; set; }

        internal IInternalBatchService<TEntity> BatchService { get { return DataView.DetailsService as IInternalBatchService<TEntity>; } }

        [Parameter]
        public bool Inline { get; set; }

        public string GuId { get; private set; }

        [Parameter]
        public bool AutoHide { get; set; }

        [Parameter]
        public bool Batch { get; set; }

        [CascadingParameter(Name = "DataView")]
        public DataView<TEntity> DataView { get; set; }

        [CascadingParameter(Name = "RowData")]
        public RowData<TEntity> RowData { get; set; }

        [Parameter]
        public Func<TEntity, Task<bool>> OnUpsertAsync { get; set; }

        [Parameter]
        public RenderFragment<RowData<TEntity>> Columns { get; set; }

        [CascadingParameter]
        internal PageData PageData { get; set; }

        [Inject]
        protected IJSRuntime jsRuntime { get; set; }
    }
}
