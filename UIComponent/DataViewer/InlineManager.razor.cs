using Caspian.Common;
using System.Threading.Tasks;
using Caspian.Common.Service;
using FluentValidation.Results;
using Caspian.Common.Extension;
using System.Runtime.CompilerServices;
using Microsoft.AspNetCore.Components;
using Microsoft.AspNetCore.Components.Forms;
using Microsoft.Extensions.DependencyInjection;

namespace Caspian.UI
{
    public partial class InlineManager<TEntity> where TEntity : class
    {
        protected Type serviceType;
        protected TEntity shadowEntity;
        protected TEntity selectedEntity;
        protected EditContext EditContext;
        protected EditContext InsertContext;
        protected RowData<TEntity> insertedEntity;
        protected CaspianContainer insertContainer;

        [CascadingParameter]
        internal PageData PageData { get; set; }

        [Parameter]
        public RowData<TEntity> RowData { get; set; }

        [Parameter]
        public DataView<TEntity> DataView { get; set; }

        [Parameter]
        public RenderFragment<RowData<TEntity>> Columns { get; set; }

        [Parameter]
        public IDictionary<string, object> TableAttrs { get; set; }

        public async Task ValidateAndUpsert(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Edit)
            {
                if (DataView.OnUpsertAsync != null && !await DataView.OnUpsertAsync(EditContext.Model as TEntity))
                    return;
                DataView.DisableInertICon(true);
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
                        change.Entity = selectedEntity;
                        change.ChangeType = ChangeType.Updated;
                        await DataView.OnChanged.InvokeAsync(change);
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
                        await DataView.UpdateAsync(EditContext.Model as TEntity);
                    selectedEntity = null;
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
                    await DataView.InsertAsync(newEntity);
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

        public async Task CancelUpsert(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Edit)
            {
                DataView.DisableInertICon(false);
                RollBackEntity();
                selectedEntity = null;
                EditContext = null;
                if (DataView.Batch && !DataView.AutoHide)
                    InsertContext = new EditContext(insertedEntity.Data);
            }
            else
                await ReadyToInsert();
            if (DataView.OnCancel.HasDelegate)
                await DataView.OnCancel.InvokeAsync(upsertMode);
            StateHasChanged();
        }

        protected void RollBackEntity()
        {
            if (shadowEntity != null && selectedEntity != null)
            {
                selectedEntity.FullCopy(shadowEntity);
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
            DataView.DisableInertICon(true);
            RollBackEntity();
            selectedEntity = entity;//.CreateNewEntity();
            EditContext = new EditContext(selectedEntity);
            shadowEntity = entity.CreateNewEntity();
            StateHasChanged();
            await DataView.FocusInsertButtonAsync();
        }

        internal async Task CreateInsert(TEntity entity = default)
        {
            if (DataView.InsertIconEnabled)
            {
                insertedEntity = new RowData<TEntity>();
                insertedEntity.UpsertMode = UpsertMode.Insert;
                insertedEntity.Data = entity ?? Activator.CreateInstance<TEntity>();
                if (DataView.DetailsService.MasterId > 0)
                    typeof(TEntity).GetForeignKey(DataView.BatchService.MasterType).SetValue(insertedEntity.Data, DataView.DetailsService.MasterId);
                if (DataView.OnOpen.HasDelegate)
                    await DataView.OnOpen.InvokeAsync(insertedEntity.Data);
                InsertContext = new EditContext(insertedEntity.Data);
                DataView.DisableInertICon(DataView.AutoHide);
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
            await base.OnInitializedAsync();
        }

        internal async Task ReadyToInsert()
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
                    await insertContainer.ResetAsync();
                    if (insertedEntity == null)
                    {
                        insertedEntity = new RowData<TEntity>();
                        insertedEntity.UpsertMode = UpsertMode.Insert;
                    }
                    insertedEntity.Data = Activator.CreateInstance<TEntity>();
                    if (DataView.DetailsService.MasterId > 0)
                        typeof(TEntity).GetForeignKey(DataView.BatchService.MasterType).SetValue(insertedEntity.Data, DataView.DetailsService.MasterId);
                    InsertContext = new EditContext(insertedEntity.Data);
                }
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
            await base.OnAfterRenderAsync(firstRender);
        }
    }
}
