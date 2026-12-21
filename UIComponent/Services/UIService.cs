using System.Data;
using Caspian.Common;
using System.Collections;
using Microsoft.JSInterop;
using Caspian.Engine.Model;
using Caspian.Common.Service;
using System.Linq.Expressions;
using Caspian.Common.Extension;
using Microsoft.Extensions.Logging;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Components;
using Microsoft.Extensions.DependencyInjection;

namespace Caspian.UI
{
    internal class UIService<TEntity>: IInternalUIService<TEntity> where TEntity : class
    {
        protected IJSRuntime jSRuntime;
        protected BaseComponentService baseComponentService;
        protected BasePageService basePageService;
        protected CaspianDataService CaspianDataService;
        protected bool hideFooter, isDevelopment;
        protected ILogger logger;
        ILookup<TEntity> lookup;

        public UIService(IServiceProvider serviceProvider)
        {
            baseComponentService = serviceProvider.GetService<BaseComponentService>();
            basePageService = serviceProvider.GetService<BasePageService>();
            CaspianDataService = serviceProvider.GetService<CaspianDataService>();
            jSRuntime = serviceProvider.GetService<IJSRuntime>();
            this.ServiceProvider = serviceProvider;
            Search = Activator.CreateInstance<TEntity>();
            UpsertData = Activator.CreateInstance<TEntity>();
            UserId = ServiceProvider.GetService<CaspianDataService>().UserId;
            logger = serviceProvider.GetService<ILogger>();
            if (UpsertData is BaseEntity baseEntity)
                baseEntity.UpsertUserId = UserId;
        }

        public IEnumSearch<TValue> GetEnumField<TValue>(Expression<Func<TEntity, TValue>> lambda) where TValue : Enum
        {
            return new EnumSearch<TValue>(lambda.Body, (this as IInternalSearchService<TEntity>).EnumFields);
        }

        public Action OnDataViewInitialize {  get; set; }

        public Action OnEntitySearchInitialize { get; set; }

        /// <summary>
        /// For one to one relation use this data
        /// </summary>
        internal MasterOtherCrudService OtherCrudServiceData { get; private set; }

        IList<ValueTypeContainer> IInternalSearchService<TEntity>.ValueTypes { get; set; }

        internal int UserId { get; private set; }

        public IServiceProvider ServiceProvider { get; private set; }

        public Window Window { get; private set; }

        public IEntityTabPanel EntityTabPanel { get; private set; }

        public DataView<TEntity> DataView { get; private set; }

        public EntitySearch<TEntity> EntitySearch { get; private set; }

        protected bool HideInsertIcon { get; set; }

        public CaspianForm<TEntity> Form { get; private set; }

        public TEntity UpsertData { get; protected set; }

        public TEntity Search { get; protected set; }

        public Action<TEntity> OnCreate { get; set; }

        public Func<IServiceProvider, TEntity, Task<bool>> OnUpsert { get; set; }

        /// <summary>
        /// This event Fired After data saving 
        /// </summary>
        public Func<IServiceProvider, TEntity, Task> OnAfterUpsertAsync { get; set; }

        internal IBaseService<TEntity> BaseService { get; private set; }

        IDictionary<string, SearchType> IInternalSearchService<TEntity>.SearchData { get; set; }

        async Task IInternalSearchService<TEntity>.SelectItemOnLookup()
        {
            await lookup.SelectOnLookup(true);
        }

        public async Task CloseWindow()
        {
            if (Window != null)
                await Window.Close();
        }

        public async Task<TEntity> ReloadForUpdate(int id) => await FetchAsync(id);

        #region Methods for override on subclass 

        /// <summary>
        /// This Method create Validator & CRUD Service. it's can be override and create Master-Details service in sub class
        /// </summary>
        /// <returns>Service is Used for validation and CRUD</returns>
        protected virtual IBaseService<TEntity> CreateService(IServiceScope scope)
        {
            return scope.GetService<IBaseService<TEntity>>();
        }

        protected virtual TEntity InitializeBeforeUpsert(IBaseService<TEntity> service)
        {
            service.OtherTypeIn1To1Relationship = OtherCrudServiceData?.OtherType;
            /// In One-To-One Relationship Before Upsert maybe we have many One-To-One Relationship data, But we save only one of them.
            /// We clear other One-To-One relationship data and keep this data in tempEntity object to use it to reset data after Upsert
            TEntity tempEntity = default;
            if (OtherCrudServiceData != null)
            {
                var properties = typeof(TEntity).GetOneToOneProperties();
                service.OtherTypeIn1To1Relationship = OtherCrudServiceData.OtherType != typeof(TEntity) ? OtherCrudServiceData.OtherType : null;
                tempEntity = Activator.CreateInstance<TEntity>();
                foreach (var property in properties)
                {
                    var value = property.GetValue(UpsertData);
                    property.SetValue(tempEntity, value);
                    if (property.PropertyType != OtherCrudServiceData.OtherType)
                        property.SetValue(UpsertData, null);
                }
            }
            return tempEntity;
        }

        protected virtual string GetUpsertMessage(UpsertMode upsertMode)
        {
            if (upsertMode == UpsertMode.Insert)
                return "Successfully saved.";
            return "Successfully Updated.";
        }

        protected virtual async Task InitializeAfterUpsert(TEntity tempEntity, UpsertMode upsertMode)
        {
            if (OtherCrudServiceData != null)
            {
                var properties = typeof(TEntity).GetOneToOneProperties();
                if (properties != null)
                {
                    foreach (var info in properties)
                    {
                        var value = info.GetValue(tempEntity);
                        info.SetValue(UpsertData, value);
                    }
                }
            }
            if (DataView != null)
            {
                if (upsertMode == UpsertMode.Insert)
                {
                    var id = Convert.ToInt32(typeof(TEntity).GetPrimaryKey().GetValue(UpsertData));
                    await DataView.SelectRowById(id);
                    if (Window == null)
                        StateHasChanged();
                }
                else
                    await DataView.ReloadAsync();
            }
            if (OtherCrudServiceData != null)
               EntityTabPanel.ChangeState();
            else
            {
                UpsertData = Activator.CreateInstance<TEntity>();
                Form.SetModel(UpsertData);
                if (UpsertData is BaseEntity baseEntity)
                    baseEntity.UpsertUserId = UserId;
                if (Window == null)
                {
                    if (OnCreate != null)
                        OnCreate(UpsertData);
                    StateHasChanged();
                }
                else
                    await Window.Close();
            }
            var message = GetUpsertMessage(upsertMode);
            if (message != null)
                await jSRuntime.InvokeVoidAsync("caspian.common.showMessage", message);
        }

        /// <summary>
        /// This Method Execute on form submit(form submitted and data is valid). 
        /// We Use this method to Initialize entity before of validate 
        /// Note: This method override in sub class **DON'T CLEAR IT**
        /// </summary>
        protected virtual void InitializeBeforeValidation(TEntity entity)
        {
            if (entity is BaseEntity baseEntity)
                baseEntity.UpsertDate = DateTime.Now;
            var data = Form.CrudServiceData;
            if (data != null)
            {
                var info = typeof(TEntity).GetForeignKey(data.MasterType);
                var foreignKeyType = info.PropertyType.GetUnderlyingType();
                info.SetValue(entity, Convert.ChangeType(data.MasterId, foreignKeyType));
            }
        }

        /// <summary>
        /// This Method Execute after form valid-submit(form submitted and data is valid). 
        /// It call Insert-Update methods of Validator-Service(BaseService)) to upsert and then initialize Data & Components (UpsertData, Form, DataView, ...)
        /// </summary>
        protected virtual async Task UpsertAndInitializeAfterValidate(TEntity entity)
        {
            var result = true;
            var id = Convert.ToInt32(typeof(TEntity).GetPrimaryKey().GetValue(UpsertData));
            using var scope = CreateScope();
            scope.SetUserId(UserId);
            if (OnUpsert != null)
                result = await OnUpsert.Invoke(scope.ServiceProvider, UpsertData);
            if (!result)
                return;
            var service = CreateService(scope);
            InitializeValidatorService(service);
            var tempEntity = InitializeBeforeUpsert(service);
            if (id == 0)
                await service.AddAsync(UpsertData);
            else
                await service.UpdateAsync(UpsertData);
            await service.SaveChangesAsync();
            if (OnAfterUpsertAsync != null)
                await OnAfterUpsertAsync(scope.ServiceProvider, UpsertData);
            if (service.Context?.Database?.CurrentTransaction != null)
            {
                Console.ForegroundColor = ConsoleColor.Yellow;
                Console.WriteLine("Warning: Transaction Rollbacked by Caspian infrastructure");
                Console.ResetColor();
                service.Context.Database.CurrentTransaction.Rollback();
            }
            await InitializeAfterUpsert(tempEntity, id == 0 ? UpsertMode.Insert : UpsertMode.Edit);
        }

        protected virtual async Task InitializeAfterRemove(TEntity entity)
        {
            await DataView.ReloadAsync();
        }

        /// <summary>
        /// This Method is used for Initialize Validator-Service. It can be override to initialize service in child class
        /// </summary>
        protected virtual void InitializeValidatorService(IBaseService<TEntity> service)
        {
            (service as BaseService<TEntity>).CrudId = CrudId ?? 0;
        }

        internal int? CrudId
        {
            get
            {
                if (UpsertData == null)
                    return null;
                var value = typeof(TEntity).GetPrimaryKey().GetValue(UpsertData);
                return Convert.ToInt32(value);
            }
        }

        protected virtual async Task InitializeOnUpsert(TEntity entity)
        {
            var value = Convert.ToInt32(typeof(TEntity).GetPrimaryKey().GetValue(entity));
            if (value != 0)
            {
                using var service = CreateScope().GetService<BaseService<TEntity>>();
                UpsertData = await service.SingleAsync(value);
            }
            else
            {
                UpsertData = Activator.CreateInstance<TEntity>();
                /// In Master-Detail Crud set masterId in detail
                if (DataView?.CrudServiceData != null)
                {
                    var masterInfo = typeof(TEntity).GetForeignKey(DataView.CrudServiceData.MasterType);
                    masterInfo.SetValue(UpsertData, DataView.CrudServiceData.MasterId);
                }
                if (UpsertData is BaseEntity baseEntity)
                    baseEntity.UpsertUserId = UserId;
            }
            if (OtherCrudServiceData != null)
                OtherCrudServiceData.OtherType = null;
            if (Form != null)
                Form.Model = UpsertData;
            if (Window != null)
                await Window.Open();
            StateHasChanged();
            await Task.Delay(100);
            if (Form != null)
                await Form.FocusAsync();
        }

        protected virtual void DataViewInitializer()
        {
            DataView.Search = Search;
            DataView.ShowInsertIcon = DataView.ShowInsertIcon ?? !HideInsertIcon;
            DataView.HideFooter = DataView.HideFooter ?? hideFooter;
            
            if (DataView.CrudServiceData != null)
            {
                var dataService = DataView.CrudServiceData;
                if (dataService != null)
                {
                    var param = Expression.Parameter(typeof(TEntity), "t");
                    var masterInfo = typeof(TEntity).GetForeignKey(dataService.MasterType);
                    Expression expr = Expression.Property(param, masterInfo);
                    var masterId = Convert.ChangeType(dataService.MasterId, masterInfo.PropertyType);
                    DataView.InternalConditionExpr = Expression.Equal(expr, Expression.Constant(masterId));
                }
            }

            DataView.OnInternalUpsert = EventCallback.Factory.Create<TEntity>(this, InitializeOnUpsert);

            DataView.OnInternalDelete = EventCallback.Factory.Create<TEntity>(this, async entity =>
            {
                using var scope = CreateScope();
                scope.SetUserId(UserId);
                var service = CreateService(scope);
                var id = Convert.ToInt32(typeof(TEntity).GetPrimaryKey().GetValue(entity));
                var old = await service.SingleAsync(id);
                var result = await service.ValidateRemoveAsync(old);
                if (result.IsValid)
                {
                    if (!DataView.DeleteMessage.HasValue() || await Confirm(DataView.DeleteMessage))
                    {
                        await service.RemoveAsync(id);
                        await service.SaveChangesAsync();
                        await jSRuntime.InvokeVoidAsync("caspian.common.showMessage", "Successfully deleted.");
                        await InitializeAfterRemove(old);
                    }
                }
                else
                    await jSRuntime.InvokeVoidAsync("caspian.common.showMessage", result.Errors[0].ErrorMessage);
            });
            if (OnDataViewInitialize != null)
                OnDataViewInitialize.Invoke();
        }

        #endregion

        #region Methods for Initialize Components. This Methods Call from components(DataView, Form, TypeWindow, ...) For intialize
        public void ChildTabPanelItemInitialize(Type detailType) => OtherCrudServiceData.OtherType = detailType;
        
        public void TabPanelInitializer(IEntityTabPanel tabPanel)
        {
            EntityTabPanel = tabPanel;
            OtherCrudServiceData = new MasterOtherCrudService();
        }

        public void FormInitializer(CaspianForm<TEntity> form)
        {
            Form = form;
            
            if (UpsertData == null)
            {
                UpsertData = Activator.CreateInstance<TEntity>();
                if (UpsertData is BaseEntity baseEntity)
                    baseEntity.UpsertUserId = UserId;

            }
            if (OnCreate != null)
                OnCreate(UpsertData);
            Form.Model = UpsertData;
            Form.OnInternalReset = EventCallback.Factory.Create(this, async () =>
            {
                if (Window != null)
                    await Window?.Close();
                StateHasChanged();
            });
            Form.OnInternalSubmit = EventCallback.Factory.Create<TEntity>(this, InitializeBeforeValidation);
            Form.OnInternalValidSubmit = EventCallback.Factory.Create<TEntity>(this, UpsertAndInitializeAfterValidate);
        }

        public void DataViewInitializer(DataView<TEntity> dataView)
        {
            DataView = dataView;
            if (DataView == null)
                return;
            DataViewInitializer();
        }

        public void WindowInitializer(Window window)
        {
            Window = window;
            if (window != null)
            {
                Window.OnInternalClose = EventCallback.Factory.Create(this, StateHasChanged);
                Window.OnInternalOpen = EventCallback.Factory.Create(this, async () =>
                {
                    await Task.Delay(100);
                    await Form.FocusAsync();
                });
            }
        }

        public void CaspianValidationValidatorInitializer(CaspianValidationValidator<TEntity> validator)
        {
            validator.OnBeforeValidation = service => InitializeValidatorService(service);
        }

        public void EntitySearchInitializer(EntitySearch<TEntity> entitySearch)
        {
            EntitySearch = entitySearch;
            if (OnEntitySearchInitialize != null)
                OnEntitySearchInitialize();
        }
        #endregion

        /// <summary>
        /// Open Window to validate and upsert the entity. In this case window has form that bind to entity
        /// </summary>
        /// <param name="id">key of entity</param>
        /// <returns>Task</returns>
        public async Task OpenWindow(int? id)
        {
            if (id == null)
            {
                UpsertData = Activator.CreateInstance<TEntity>();
                if (UpsertData is BaseEntity baseEntity)
                    baseEntity.UpsertUserId = UserId;
            }
            else
            {
                using var service = CreateScope().GetService<IBaseService<TEntity>>();
                UpsertData = await service.SingleAsync(id.Value);
            }
            await Window.Open();
            StateHasChanged();
            await Task.Delay(100);
            if (Form != null)
                await Form.FocusAsync();
        }

        /// <summary>
        /// This Method Call form Lookup-window (In lookup-window we hide footer of Data-View)
        /// </summary>
        public void HideFooter() => hideFooter = true;

        void IInternalSearchService<TEntity>.LookupInitializer(ILookup<TEntity> lookup) => this.lookup = lookup;

        public bool IsLookup() => lookup != null;

        /// <summary>
        /// This Method Call form Lookup-window (In lookup-window we Hide Insert-Icon)
        /// </summary>
        public void OnlyForSearch() => HideInsertIcon = true;

        /// <summary>
        /// This Method is used In One-To-One relationship to Fetch Other-Entity. 
        /// For Example fetch Address in Employee-Address relationship
        /// </summary>
        public async Task UpdateChildOfModelAsync(Type childType)
        {
            OtherCrudServiceData.OtherType = childType;
            if (childType != typeof(TEntity) && UpsertData != null && !childType.IsCollectionType()) 
            {
                var info = typeof(TEntity).GetProperties().Single(t => t.PropertyType == childType);
                var detail = info.GetValue(UpsertData);
                if (detail == null)
                {
                    if (CrudId > 0)
                    {
                        using var service = CreateScope().GetService<IBaseService<TEntity>>();
                        var old = await service.GetAll().Include(info.Name).SingleAsync(CrudId.Value);
                        detail = info.GetValue(old);
                    }
                    if (detail == null)
                        detail = Activator.CreateInstance(childType);
                }
                info.SetValue(UpsertData, detail);
            }
        }

        public async Task<bool> UpdateAsync()
        {
            var pKey = typeof(TEntity).GetPrimaryKey();
            using var service = CreateScope().GetService<IBaseService<TEntity>>();
            var old = await service.SingleOrDefaultAsync(CrudId.Value);
            if (old == null)
                await jSRuntime.InvokeVoidAsync("caspian.common.showMessage", $"Item with id {CrudId.Value} has removed");
            else
            {
                old.CopySimpleProperty(UpsertData);
                var result = await service.ValidateAsync(old);
                if (result.IsValid)
                {
                    await service.UpdateAsync(old);
                    await service.SaveChangesAsync();
                    await DataView?.ReloadAsync();
                    return true;
                }
                else
                    await jSRuntime.InvokeVoidAsync("caspian.common.showMessage", result.Errors.First().ErrorMessage);
            }
            return false;
        }

        public async Task<TEntity> FetchAsync(int? id)
        {
            var tempId = id ?? CrudId ?? 0;
            if (tempId > 0)
            {
                using var service = CreateScope().GetService<IBaseService<TEntity>>();
                if (service == null)
                    throw new CaspianException($"Service of type IBaseService<{typeof(TEntity)} not 'Implemented' and 'Injected'");
                var old = await service.SingleOrDefaultAsync(tempId);
                var pKey = typeof(TEntity).GetPrimaryKey();
                if (old != null)
                {
                    UpsertData.CopyEntity(old);
                    if (pKey.PropertyType == typeof(int))
                        pKey.SetValue(UpsertData, tempId);
                    else
                        pKey.SetValue(UpsertData, Convert.ChangeType(tempId, pKey.PropertyType));
                }
            }
            return UpsertData;
        }

        public void StateHasChanged()
        {
            var page = baseComponentService.Target as BasePage;
            if (page == null)
                throw new CaspianException("You must inherits from BasePage and add this code to page: base.BuildRenderTree(__builder);");
            page.ChangeState();
        }

        protected IServiceScope CreateScope()
        {
            var scope = ServiceProvider.CreateScope();
            UserId = ServiceProvider.GetService<CaspianDataService>().UserId;
            scope.SetUserId(UserId);
            return scope;
        }

        protected async Task<bool> Confirm(string message)
        {
            if (baseComponentService.MessageBox == null)
                throw new CaspianException("You must inherits from BasePage and add this code to page: base.BuildRenderTree(__builder);");
            var window = basePageService.Peek();
            if (window !=  null) 
                return await window.GetMessageBox().Confirm(message);
            
            return await baseComponentService.MessageBox.Confirm(message);
        }

        public IDictionary<string, ICollection> EnumFields { get; set; }
    }
}
