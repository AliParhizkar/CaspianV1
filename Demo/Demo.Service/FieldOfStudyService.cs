using System;
using Demo.Model;
using Caspian.Common.Service;

namespace Demo.Service
{
    public class FieldOfStudyService: BaseService<FieldOfStudy>
    {
        public FieldOfStudyService(IServiceProvider provider)
            :base(provider) 
        {
            
        }
    }
}
