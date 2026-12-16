using Caspian.Common;
using System.Reflection;
using Caspian.Common.Extension;
using Microsoft.AspNetCore.Components;
using System.ComponentModel.DataAnnotations;

namespace Caspian.UI
{
    public partial class RadioList<TValue> : CBaseInput<TValue>, IRadioList
    {
        string className;
        Dictionary<TValue, string> dic;
        async void UpdateValue(TValue value)
        {
            Value = value;
            if (ValueChanged.HasDelegate)
                await ValueChanged.InvokeAsync(value);
            if (OnChange.HasDelegate)
                await OnChange.InvokeAsync();
        }

        [Parameter]
        public DefaultLayout DefaultLayout { get; set; } = DefaultLayout.SpaceBetween;

        [Parameter]
        public string ClassName { get; set; }

        [Parameter]
        public bool ShowTitle { get; set; }

        [Parameter]
        public Func<TValue, bool> FilterFunc { get; set; }

        [Parameter]
        public Func<TValue, bool> DisableFunc { get; set; }

        public object GetValue()
        {
            return Value;
        }

        public async Task ChangeValueAsync(object value)
        {
            Value = (TValue)Convert.ChangeType(value, typeof(TValue).GetUnderlyingType());
            if (ValueChanged.HasDelegate)
                await ValueChanged.InvokeAsync(Value);
            if (OnChange.HasDelegate)
                await OnChange.InvokeAsync(Value);
        }

        protected override void OnInitialized()
        {
            if (ChildContent == null)
            {
                var type = typeof(TValue).GetUnderlyingType();
                if (type.IsEnum)
                {
                    dic = new Dictionary<TValue, string>();
                    foreach (FieldInfo fi in type.GetFields().Where(t => !t.IsSpecialName).OrderBy(t => t.GetValue(null)))
                    {
                        var value = (TValue)fi.GetValue(null);
                        if (FilterFunc == null || FilterFunc(value))
                        {
                            var da = fi.GetCustomAttribute<DisplayAttribute>();
                            if (da != null)
                                dic.Add(value, da.Name);
                            else
                                dic.Add(value, fi.Name);
                        }
                    }
                }
            }
            base.OnInitialized();
        }

        [Parameter]
        public EventCallback OnChangeValue { get; set; }

        [Parameter]
        public IList<SelectListItem> Source { get; set; }

        [Parameter]
        public RenderFragment ChildContent { get; set; }

        protected override void OnParametersSet()
        {
            className = "justify-content-" + DefaultLayout.GetCssClassName();
            if (ClassName.HasValue())
                className += $" {ClassName}";
            if (ShowTitle)
                className += " c-container";
            base.OnParametersSet();
        }

    }
}
