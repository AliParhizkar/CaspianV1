using Microsoft.AspNetCore.Components;

namespace Caspian.UI
{
    public partial class DataToolsBar<TEntity> where TEntity: class
    {
        [Parameter]
        public bool ShowInsertIcon { get; set; }

        [Parameter]
        public bool DisableInsertIcon { get; set; }

        [CascadingParameter(Name = "DataView")]
        public DataView<TEntity> DataView { get; set; }

        [Parameter]
        public EventCallback<TEntity> OnInsertButtonClicked { get; set; }

        protected virtual async Task OpenAddForm()
        {
            if (!DisableInsertIcon)
            {
                var entity = Activator.CreateInstance<TEntity>();
                if(DataView.Editor != null)
                {
                    if (DataView.Editor.OnOpen.HasDelegate)
                        await DataView.Editor.OnOpen.InvokeAsync(entity);
                    if (DataView.Inline && OnInsertButtonClicked.HasDelegate)
                        await OnInsertButtonClicked.InvokeAsync(entity);
                }
                if (DataView is ListView<TEntity> listView && listView.UpsertType != UpsertType.Inline)
                    await listView.OpenPopupWindow();
                if (DataView.Editor != null && DataView.Editor.OnInternalUpsert.HasDelegate)
                    await DataView.Editor.OnInternalUpsert.InvokeAsync(entity);
                await DataView.OnInternalUpsert.InvokeAsync(entity);
            }
        }
    }
}
