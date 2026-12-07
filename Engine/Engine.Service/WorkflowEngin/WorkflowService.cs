using Caspian.Common;
using Caspian.Common.Service;

namespace Caspian.Engine.Service
{
    public class WorkflowService : BaseService<Workflow>
    {
        public WorkflowService(IServiceProvider provider)
            :base(provider)
        {
            RuleFor(t => t.Title).Required().UniqueAsync("A workflow with this title already exists");
        }

        public void CheckExist(int workflowId)
        {
            if (!GetAll().Any(t => t.Id == workflowId))
                throw new Exception("This workflow has been deleted from the system", null);
        }
    }
}
