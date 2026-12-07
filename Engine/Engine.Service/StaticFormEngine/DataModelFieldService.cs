using Caspian.Common;
using Caspian.Common.Service;
using Microsoft.EntityFrameworkCore;

namespace Caspian.Engine.Service
{
    public class DataModelFieldService : BaseService<DataModelField>
    {
        public DataModelFieldService(IServiceProvider provider)
            :base(provider)
        {
            RuleFor(t => t.EntityFullName).Custom(t => t.EntityFullName.HasValue() && t.FieldType.HasValue, "Only one of the entity type and the field type can be set")
                .Custom(t => !t.EntityFullName.HasValue() && t.FieldType == null, "Either the entity type or the field type must be set")
                .UniqueAsync("The data model already has a parameter of this entity type");
            
            
            RuleFor(t => t.FieldType).Custom(t => t.EntityFullName.HasValue() && t.FieldType.HasValue, "Only one of the entity type and the field type can be set")
                .Custom(t => !t.EntityFullName.HasValue() && t.FieldType == null, "Either the entity type or the field type must be set")
                .CustomAsync(async t => 
                {
                    if (t.FieldType != DataModelFieldType.MultiOptions && t.Id > 0)
                        return await new DataModelOptionService(provider).GetAll().AnyAsync(u => u.FieldId == t.Id);
                    return false;
                }, "The field has options, so its type cannot be changed");
            
            RuleFor(t => t.Title).Required().UniqueAsync(t => t.DataModelId, "The form already has an object with this title");
            RuleFor(t => t.EntityTypeId).Required(t => t.FieldType == DataModelFieldType.Relational)
                .Custom(t => t.EntityTypeId.HasValue && t.FieldType != DataModelFieldType.Relational, "The entity type must be empty");
            RuleFor(t => t.FieldName).Required().UniqueAsync(t => t.DataModelId, "The form already has an object with this title")
                .CustomValue(t => t.IsValidIdentifire(), "Use only Latin letters and digits in the variable name");
        }

        public static string GetFieldTypeName(DataModelField field)
        {
            if (field.EntityFullName.HasValue())
                return field.EntityFullName;
            switch (field.FieldType.Value)
            {
                case DataModelFieldType.String:
                    return "string";
                case DataModelFieldType.Integer:
                    return "int?";
                case DataModelFieldType.Decimal:
                    return "decimal?";
                case DataModelFieldType.Date:
                    return "DateTime?";
                case DataModelFieldType.Relational:
                    return "int?";
                case DataModelFieldType.MultiOptions:
                    return field.FieldName;
                default: throw new NotImplementedException("Not implemented");
            }
        }
    }

    internal static class StringExtenssion
    {
        public static bool IsValidIdentifire(this string str )
        {
            if (!str.HasValue())
                return false;
            var upper = str.ToUpper();
            if (upper[0] < 'A' || upper[0] > 'Z')
                return true;
            var isInvalid = false;
            foreach(var chr in upper)
            {
                if(chr < '0' || chr > '9' && chr < 'A' || chr > 'Z')
                    isInvalid = true;
            }
            return isInvalid;
        }
    }
}
