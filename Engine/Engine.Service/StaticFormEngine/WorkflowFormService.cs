using System.Text;
using Caspian.Common;
using Caspian.Common.Service;
using Caspian.Common.Extension;
using Microsoft.EntityFrameworkCore;

namespace Caspian.Engine.Service
{
    public class WorkflowFormService : BaseService<Engine.WorkflowForm>
    {
        public WorkflowFormService(IServiceProvider provider)
            :base(provider)
        {
            RuleFor(t => t.Title).Required().UniqueAsync("A form with this title already exists");
            RuleFor(t => t.ColumnCount).CustomValue(t => t < 1, "There must be at least one column")
                .CustomValue(t => t > 4, "There can be at most four columns");
            RuleFor(t => t.Name).UniqueAsync("A form with this name already exists").Required().CustomValue(t => t.IsValidIdentifire(), "Use only Latin letters and digits in the class name");
        }

        public async Task<WorkflowForm> GetWorkflowForm(int workflowFormId)
        {
            var form = await GetAll().Include(t => t.Rows)
                .Include(t => t.WorkflowGroup).Include("Rows.Columns")
                .Include(t => t.DataModel).Include(t => t.DataModel.Fields)
                .Include("Rows.Columns.Component")
                .Include("Rows.Columns.Component.LookupType")
                .Include("Rows.Columns.Component.DataModelField.DataModelOptions")
                .Include("Rows.Columns.Component.DataModelField")
                .Include("Rows.Columns.Component.DataModelField.EntityType")
                .Include("Rows.Columns.InnerRows").Include("Rows.Columns.InnerRows.HtmlColumns")
                .Include("Rows.Columns.InnerRows.HtmlColumns.Component")
                .Include("Rows.Columns.InnerRows.HtmlColumns.Component.LookupType")
                .Include("Rows.Columns.InnerRows.HtmlColumns.Component.DataModelField")
                .Include("Rows.Columns.InnerRows.HtmlColumns.Component.DataModelField.DataModelOptions")
                .Include("Rows.Columns.InnerRows.HtmlColumns.Component.DataModelField.EntityType")
                .SingleAsync(workflowFormId);
            return form;
        }

    }
}
