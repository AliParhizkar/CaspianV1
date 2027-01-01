using Caspian.Common;
using System.Reflection;
using System.Threading.Tasks;
using Caspian.Common.Service;
using FluentValidation.Results;
using Caspian.Common.Extension;
using System.Linq.Dynamic.Core;
using System.Runtime.CompilerServices;
using Microsoft.AspNetCore.Components;
using Microsoft.AspNetCore.Components.Forms;
using Microsoft.Extensions.DependencyInjection;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.UI
{
    public partial class InlineManager<TEntity> where TEntity : class
    {
        protected Type serviceType;
        protected TEntity shadowEntity;
        protected bool disableInsertIcon, focusFirstControl;
        protected EditContext EditContext;
        protected EditContext InsertContext;
        protected ElementReference? inertButton;
        protected RowData<TEntity> insertedEntity;
        protected CaspianContainer insertContainer;
        protected CaspianContainer updateContainer;
        protected CaspianValidationValidator<TEntity> validator;

        [CascadingParameter]
        internal PageData PageData { get; set; }

        //[Parameter]
        //public RowData<TEntity> RowData { get; set; }

        [Parameter]
        public DataView<TEntity> DataView { get; set; }

        [Parameter]
        public RenderFragment<RowData<TEntity>> Columns { get; set; }

        [Parameter]
        public IDictionary<string, object> TableAttrs { get; set; }

        [Parameter]
        public UpsertMode UpsertMode { get; set; }

        [Parameter]
        public TEntity SelectedEntity { get; set; }

        [Parameter]
        public EventCallback<TEntity> SelectedEntityChanged { get; set; }

        [Parameter]
        public bool IsGrid { get; set; } = true;

        public async Task ValidateAndUpsert(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Edit)
            {
                if (DataView.OnUpsertAsync != null && !await DataView.OnUpsertAsync(EditContext.Model as TEntity))
                    return;
                disableInsertIcon = true;
                FormAppState.AllControlsIsValid = true;
                FormAppState.ErrorMessage = null;
                EditContext.Validate();
                EditContext.Properties.TryGetValue("AsyncValidationTask", out var asyncValidationTask);
                var result = await (Task<ValidationResult>)asyncValidationTask;
                if (result.IsValid)
                {
                    if (DataView.OnChanged.HasDelegate)
                    {
                        var change = new ChangedEntity<TEntity>();
                        change.Entity = SelectedEntity;
                        change.ChangeType = ChangeType.Updated;
                        await DataView.OnChanged.InvokeAsync(change);
                    }
                    if (DataView.DetailsService.Details == null)
                    {
                        using var scope = ServiceScopeFactory.CreateScope();
                        var service = scope.GetService<BaseService<TEntity>>();
                        await service.UpdateAsync(SelectedEntity);
                        await service.SaveChangesAsync();
                        await DataView.ReloadAsync();
                    }
                    else
                        await DataView.UpdateAsync(EditContext.Model as TEntity);
                    await SelectedEntityChanged.InvokeAsync(null);
                    if (DataView.OnSave.HasDelegate)
                        await DataView.OnSave.InvokeAsync();
                }
            }
            else
            {
                if (DataView.OnUpsertAsync != null && !await DataView.OnUpsertAsync(InsertContext.Model as TEntity))
                    return;
                FormAppState.AllControlsIsValid = true;
                FormAppState.ErrorMessage = null;
                //FormAppState.Control = null;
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
                    await UpsertAsync(newEntity, ChangeType.Added);
                    ReadyToInsert();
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
            await FocusInsertButtonAsync();
        }

        public async Task CancelUpsert(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Edit)
            {
                disableInsertIcon = false;
                RollBackEntity();
                await SelectedEntityChanged.InvokeAsync(null);
                EditContext = null;
                if (DataView.Batch && !DataView.AutoHide)
                    InsertContext = new EditContext(insertedEntity.Data);
            }
            else
                ReadyToInsert();
            if (DataView.OnCancel.HasDelegate)
                await DataView.OnCancel.InvokeAsync(upsertMode);
            StateHasChanged();
        }

        protected void RollBackEntity()
        {
            if (shadowEntity != null && SelectedEntity != null)
            {
                SelectedEntity.FullCopy(shadowEntity);
                shadowEntity = null;
            }
        }

        /// <summary>
        /// This Method 
        /// </summary>
        /// <param name="entity"></param>
        /// <returns></returns>
        internal async Task SetSelectedEntity(TEntity entity)
        {
            disableInsertIcon = true;
            RollBackEntity();
            EditContext = new EditContext(entity);
            shadowEntity = entity.CreateNewEntity();
            StateHasChanged();
            await FocusInsertButtonAsync();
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
                        var dic = DataView.ExpressionList;
                        if (DataView.ExpressionList?.ContainsKey(info.Name) == true)
                        {
                            var selectExpr = dic[info.Name];
                            var query = DataView.GetQueryForType(info.PropertyType, value);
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

        internal async Task UpsertAsync(TEntity entity, ChangeType changeType)
        {
            DataView.BatchService.UpdateDetailsByChangedEntity(entity, changeType);
            await UpdateEntityForForeignKey(entity);
            await  DataView.RefreshDataViewState(entity);
        }

        internal async Task CreateInsert(TEntity entity = default)
        {
            if (!disableInsertIcon)
            {
                insertedEntity = new RowData<TEntity>();
                insertedEntity.UpsertMode = UpsertMode.Insert;
                insertedEntity.Data = entity ?? Activator.CreateInstance<TEntity>();
                if (DataView.DetailsService.MasterId > 0)
                    typeof(TEntity).GetForeignKey(DataView.BatchService.MasterType).SetValue(insertedEntity.Data, DataView.DetailsService.MasterId);
                if (DataView.OnOpen.HasDelegate)
                    await DataView.OnOpen.InvokeAsync(insertedEntity.Data);
                InsertContext = new EditContext(insertedEntity.Data);
                focusFirstControl = true;
                StateHasChanged();
            }
        }

        protected override async Task OnInitializedAsync()
        {
            var type = typeof(IBaseService<TEntity>);
            using var scope = ServiceScopeFactory.CreateScope();
            scope.SetUserId(PageData);
            serviceType = scope.ServiceProvider.GetService(type)?.GetType();
            if (serviceType == null)
                throw new CaspianException($"Service of type {type} not implemented");
            if (!DataView.AutoHide && DataView.Inline)
                await CreateInsert();
            if (UpsertMode == UpsertMode.Edit)
            {
                disableInsertIcon = true;
                RollBackEntity();
                EditContext = new EditContext(SelectedEntity);
                shadowEntity = SelectedEntity.CreateNewEntity();
                await FocusInsertButtonAsync();
            }
            await base.OnInitializedAsync();
        }

        public async Task FocusInsertButtonAsync()
        {
            if (inertButton.HasValue)
                await inertButton.Value.FocusAsync();
        }

        internal void ReadyToInsert()
        {
            if (DataView.Inline)
            {
                if (DataView.AutoHide)
                {
                    insertedEntity = null;
                    InsertContext = null;
                }
                else
                {
                    if (insertedEntity == null)
                    {
                        insertedEntity = new RowData<TEntity>();
                        insertedEntity.UpsertMode = UpsertMode.Insert;
                    }
                    insertedEntity.Data = Activator.CreateInstance<TEntity>();
                    if (DataView.DetailsService.MasterId > 0)
                        typeof(TEntity).GetForeignKey(DataView.BatchService.MasterType).SetValue(insertedEntity.Data, DataView.DetailsService.MasterId);
                    InsertContext = new EditContext(insertedEntity.Data);
                    focusFirstControl = true;
                }
            }
        }

        internal void ResetDetailGrid()
        {
            InsertContext = null;
            disableInsertIcon = true;
            RollBackEntity();
            EditContext = null;
            if (DataView.Batch)
            {
                if (DataView.AutoHide)
                    insertedEntity = null;
                else if (insertedEntity != null)
                    InsertContext = new EditContext(insertedEntity.Data);
            }
        }

        protected override async Task OnAfterRenderAsync(bool firstRender)
        {
            if (FormAppState.Control != null)
            {
                if (FormAppState.Control.InputElement.HasValue && DataView.Inline)
                    await FormAppState.Control.FocusAsync();
                FormAppState.Control = null;
            }
            if (focusFirstControl)
            {
                focusFirstControl = false;
                if (insertContainer != null)
                    await insertContainer.FocusAsync();
                if (updateContainer != null)
                    await updateContainer.FocusAsync();
            }
            await base.OnAfterRenderAsync(firstRender);
        }
    }
}
