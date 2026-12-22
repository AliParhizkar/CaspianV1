using Microsoft.AspNetCore.Components;
using Microsoft.AspNetCore.Components.Forms;

namespace Caspian.UI
{
    public class UpsertDataView<TEntity> : ComponentBase where TEntity : class
    {
        protected RowData<TEntity> insertedEntity;
        protected EditContext EditContext;
        protected TEntity selectedEntity;
        protected EditContext InsertContext;
        protected CaspianContainer insertContainer;
        protected Type serviceType;
        protected CaspianValidationValidator<TEntity> validator;
        protected CaspianContainer updateContainer;
    }
}
