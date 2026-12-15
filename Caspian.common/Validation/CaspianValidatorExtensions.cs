using System;
using System.Net.Mail;
using FluentValidation;
using System.Reflection;
using System.ComponentModel;
using Caspian.Common.Service;
using System.Linq.Expressions;
using System.Linq.Dynamic.Core;
using Caspian.Common.Extension;
using Caspian.Common.Attributes;
using Caspian.Common.Localization;
using Microsoft.EntityFrameworkCore;
using System.Text.RegularExpressions;
using Microsoft.Extensions.DependencyInjection;
using System.ComponentModel.DataAnnotations.Schema;

namespace Caspian.Common
{
    public static class CaspianValidatorExtensions
    {
        public static string GetPropertyPath<TModel>(this ValidationContext<TModel> context)
        {
            var propertyName = context.PropertyPath;
            if (context.IsChildContext)
            {
                var basePath = context.PropertyChain.BuildPropertyPath("") + '.';
                if (propertyName.StartsWith(basePath))
                    propertyName = propertyName.Substring(basePath.Length);
            }
            return propertyName;
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> Custom<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Func<TModel, bool> func, string message)
        {
            return ruleBuilder.Custom((value, context) =>
            {
                if (func.Invoke(context.InstanceToValidate))
                    context.AddFailure(context.Localize(message));
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> Custom<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Func<TModel, string> func)
        {
            return ruleBuilder.Custom((value, context) =>
            {
                var message = func.Invoke(context.InstanceToValidate);
                if (message.HasValue())
                    context.AddFailure(context.Localize(message));
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> CheckCascadeAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Expression<Func<TModel, TProperty>> expr1, string message)
        {
            return ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                if (value != null && !value.Equals(0))
                {
                    var info = typeof(TModel).GetProperties().Single(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == context.GetPropertyPath());
                    var serviceType = typeof(IBaseService<>).MakeGenericType(info.PropertyType);
                    var provider = context.RootContextData["__ServiceProvider"] as IServiceProvider;
                    var service = provider.GetService(serviceType) as IBaseService;
                    ///Create First Expression
                    var parameter = Expression.Parameter(info.PropertyType, "t");
                    Expression firstExpr = Expression.Property(parameter, info.PropertyType.GetPrimaryKey());
                    firstExpr = Expression.Equal(firstExpr, Expression.Constant(value));
                    var secondExpression = GetExpression(context, parameter, expr1, null);
                    var expr = Expression.And(firstExpr, secondExpression);
                    var lambda = Expression.Lambda(expr, parameter);
                    var result = await service.GetAllRecords().Where(lambda).ToDynamicListAsync();
                    if (result.Count == 0)
                        context.AddFailure(context.Localize(message));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> CheckCascadeAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Expression<Func<TModel, TProperty>> expr1, Expression<Func<TModel, TProperty>> expr2,
            Expression<Func<TModel, TProperty>> path, string message)
        {
            return ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                if (value != null && !value.Equals(0))
                {
                    var info = typeof(TModel).GetProperties().Single(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == context.GetPropertyPath());
                    var serviceType = typeof(IBaseService<>).MakeGenericType(info.PropertyType);
                    var provider = context.RootContextData["__ServiceProvider"] as IServiceProvider;
                    var service = provider.GetService(serviceType) as IBaseService;
                    ///Create First Expression
                    var parameter = Expression.Parameter(info.PropertyType, "t");
                    Expression firstExpr = Expression.Property(parameter, info.PropertyType.GetPrimaryKey());
                    firstExpr = Expression.Equal(firstExpr, Expression.Constant(value));
                    var secondExpression = GetExpression(context, parameter, expr1, null);
                    var expr = Expression.And(firstExpr, secondExpression);
                    var thirdExpression = GetExpression(context, parameter, expr2, path);
                    expr = Expression.And(expr, thirdExpression);
                    var lambda = Expression.Lambda(expr, parameter);
                    var result = await service.GetAllRecords().Where(lambda).ToDynamicListAsync();
                    if (result.Count == 0)
                        context.AddFailure(context.Localize(message));
                }
            });
        }

        static Expression GetExpression<TModel>(ValidationContext<TModel> context, ParameterExpression parameter, LambdaExpression expression, LambdaExpression path)
        {
            var expr = expression.Body;
            if (expr.NodeType == ExpressionType.Convert)
                expr = (expr as UnaryExpression).Operand;
            if (expr.NodeType == ExpressionType.MemberAccess)
            {
                var member = (expr as MemberExpression).Member as PropertyInfo;
                var value = member.GetValue(context.InstanceToValidate);
                if (path == null)
                {
                    var otherType = typeof(TModel).GetProperties().Single(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == member.Name).PropertyType;
                    var fKey = parameter.Type.GetForeignKey(otherType);
                    expr = Expression.Property(parameter, fKey);
                    if (fKey.IsNullableType())
                        expr = Expression.Property(expr, "Value");
                    return Expression.Equal(expr, Expression.Constant(value));
                }
                var info = typeof(TModel).GetProperties().Single(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == context.GetPropertyPath());
                expr = path.Body;
                if (expr.NodeType == ExpressionType.Convert)
                    expr = (expr as UnaryExpression).Operand;
                var str = expr.ToString();
                str = str.Substring(str.IndexOf('.') + 1);
                if (!str.StartsWith(info.Name))
                    throw new CaspianException($"Error: PathExpression should start with {context.PropertyPath}");
                str = str.Substring(str.IndexOf('.') + 1);
                expr = parameter.CreateMemberExpresion(str);
                info = (expr as MemberExpression).Member as PropertyInfo;
                info = info.DeclaringType.GetProperties().SingleOrDefault(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == info.Name);
                var info1 = typeof(TModel).GetProperties().Single(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == member.Name);
                if (info.PropertyType != info1.PropertyType)
                    throw new CaspianException($"Error: Path is invalid: Path should be a ForeignKey for type {info1.PropertyType.Name} but it is a ForeignKey for type {info.PropertyType.Name}");
                expr = Expression.Equal(expr, Expression.Constant(value));

                return expr;
            }
            throw new NotImplementedException("Not implemented");
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> CustomAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Func<TModel, Task<bool>> func, string message)
        {
            return ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                if (await func.Invoke((TModel)context.InstanceToValidate))
                    context.AddFailure(context.Localize(message));
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> CustomAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Func<TModel, Task<string>> func)
        {
            return ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                var message = await func.Invoke(context.InstanceToValidate);
                if (message.HasValue())
                    context.AddFailure(context.Localize(message));
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> CustomValue<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Func<TProperty, bool> func, string message)
        {
            return ruleBuilder.Custom((value, context) =>
            {
                if (func.Invoke(value))
                    context.AddFailure(context.Localize(message));
            });
        }

        /// <summary>
        /// The language of the user being validated, taken from the validating service's <see cref="CaspianDataService"/>.
        /// English when it isn't known.
        /// </summary>
        public static Language GetLanguage<TModel>(this ValidationContext<TModel> context)
        {
            if (context.RootContextData.TryGetValue("__ServiceProvider", out var value) && value is IServiceProvider provider)
                return provider.GetService<CaspianDataService>()?.Language ?? Language.En;
            return Language.En;
        }

        /// <summary>
        /// Translates a message into the language of the user being validated (see <see cref="CaspianTexts"/>).
        /// With arguments, the message is a format text such as "There is no {0} with ID {1}".
        /// </summary>
        public static string Localize<TModel>(this ValidationContext<TModel> context, string text, params object[] args)
        {
            var language = context.GetLanguage();
            if (args == null || args.Length == 0)
                return CaspianTexts.Get(text, language);
            return CaspianTexts.Format(text, language, args);
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> Required<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder, 
            Func<TModel, bool> func = null, string message = null)
        {
            return ruleBuilder.Custom((value, context) =>
            {
                if (value is string && Convert.ToString(value) == "")
                    value = default(TProperty);
                if ((value == null) && func?.Invoke((TModel)context.InstanceToValidate) != false)
                {
                    // Don't assign to message: every validation run shares it, so the first run's text and language would stick.
                    context.AddFailure(message == null ? context.Localize("Please specify the {0}", context.GetDisplayName())
                        : context.Localize(message));
                }
            });
        }

        /// <summary>
        /// The translated label of the property being validated: its [DisplayName], or FluentValidation's name for it.
        /// </summary>
        static string GetDisplayName<TModel>(this ValidationContext<TModel> context)
        {
            var path = context.PropertyPath;
            if (context.IsChildContext)
            {
                /// For 1 to 1 relationship we should remove master path from property path
                var parentPropertyName = context.PropertyChain.BuildPropertyPath("") + '.';
                if (path.StartsWith(parentPropertyName))
                    path = path.Substring(parentPropertyName.Length);
            }
            var index = path.IndexOf(']');
            if (index >= 0)
                path = path.Substring(index + 2);
            var attr = typeof(TModel).GetMyProperty(path)?.GetCustomAttribute<DisplayNameAttribute>();
            return context.Localize(attr == null ? context.DisplayName : attr.DisplayName);
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> Range<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder, TProperty min, TProperty max, string message = null) where TProperty : IComparable
        {
            return ruleBuilder.Custom((value, context) =>
            {
                if (value != null && (value.CompareTo(min) < 0  || value.CompareTo(max) > 0))
                {
                    // A caller's message uses {0} for min and {1} for max.
                    if (message == null)
                        context.AddFailure(context.Localize("The value of {0} should be between {1} and {2}", context.GetDisplayName(), min, max));
                    else
                        context.AddFailure(context.Localize(message, min, max));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> MobileNumber<TModel>(this IRuleBuilder<TModel, string> ruleBuilder)
        {
            return ruleBuilder.Custom((mobileNumber, context) =>
            {
                if (mobileNumber != null)
                {
                    var strMobileNumber = mobileNumber.ToString();
                    if (!Regex.IsMatch(strMobileNumber, "09\\d{9}"))
                        context.AddFailure(context.Localize("The mobile number must be 11 digits and start with 09"));
                }
            });
        }

        static bool CheckIdCard(this string idCard, char? delimiterChar)
        {
            if (delimiterChar.HasValue)
            {
                if (idCard[3] != delimiterChar || idCard[10] != delimiterChar)
                    return false;
                idCard = idCard.Replace(delimiterChar.ToString(), "");
            }
            if (idCard.Length != 10)
                return false;
            var sum = 0;
            for (var i = 0; i < 9; i++)
            {
                int chrValue = 0;
                if (int.TryParse(idCard[i].ToString(), out chrValue))
                    sum += (10 - i) * chrValue;
                else
                    return false;
            }
            var rem = sum % 11;
            if (rem >= 2)
                rem = 11 - rem;
            return rem == Convert.ToInt32(idCard[9].ToString());
        }

        public static IRuleBuilderOptionsConditions<TModel, string> CheckIdCard<TModel>(this IRuleBuilder<TModel, string> ruleBuilder, char? delimiterChar = null)
        {
            return ruleBuilder.Custom((idCard, context) =>
            {
                if (idCard.HasValue())
                {
                    if (!idCard.CheckIdCard(delimiterChar))
                        context.AddFailure(context.Localize("The national ID number is invalid"));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> CheckRegularExpressions<TModel>(this IRuleBuilder<TModel, string> ruleBuilder, string regularExpression, string errorMessage)
        {
            return ruleBuilder.Custom((value, context) =>
            {
                if (value.HasValue())
                {
                    var reg = new Regex(regularExpression);
                    if (!reg.IsMatch(value))
                        context.AddFailure(context.Localize(errorMessage));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> CheckEmail<TModel>(this IRuleBuilder<TModel, string> ruleBuilder, string errorMessage = "The email address is invalid")
        {
            return ruleBuilder.Custom((email, context) =>
            {
                if (email.HasValue())
                {
                    // Valid only if the whole text is the address, not for example a display name followed by <address>.
                    var isValid = MailAddress.TryCreate(email, out var address) && address.Address.Equals(email, StringComparison.OrdinalIgnoreCase);
                    if (!isValid)
                        context.AddFailure(context.Localize(errorMessage));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> CheckUrl<TModel>(this IRuleBuilder<TModel, string> ruleBuilder, string errorMessage = "The URL is invalid")
        {
            return ruleBuilder.Custom((url, context) =>
            {
                if (url.HasValue())
                {
                    var result = Uri.TryCreate(url, UriKind.Absolute, out var uri);
                    if (!result || uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps)
                        context.AddFailure(context.Localize(errorMessage));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> TelNumber<TModel>(this IRuleBuilder<TModel, string> ruleBuilder)
        {
            return ruleBuilder.Custom((telNumber, context) =>
            {
                if (telNumber.HasValue())
                {
                    var strTelNumber = telNumber.ToString();
                    if (strTelNumber.Length > 11 || strTelNumber.Length < 8)
                        context.AddFailure(context.Localize("The phone number must have 8 to 11 digits"));
                    if (!strTelNumber.StartsWith("0") || strTelNumber.StartsWith("09"))
                        context.AddFailure(context.Localize("The phone number format is invalid"));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> AreaCode<TModel>(this IRuleBuilder<TModel, string> ruleBuilder)
        {
            return ruleBuilder.Custom((areaCode, context) =>
            {
                if (areaCode.HasValue())
                {
                    if (areaCode.Length != 3)
                        context.AddFailure(context.Localize("The area code must be 3 digits"));
                    else if (!areaCode.StartsWith("0") || areaCode.StartsWith("09"))
                        context.AddFailure(context.Localize("The area code format is invalid"));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> ShortTelNumber<TModel>(this IRuleBuilder<TModel, string> ruleBuilder)
        {
            return ruleBuilder.Custom((telNumber, context) =>
            {
                if (telNumber.HasValue())
                {
                    var strTelNumber = telNumber.ToString();
                    if (strTelNumber.Length > 8 || strTelNumber.Length < 5)
                        context.AddFailure(context.Localize("The phone number must have 5 to 8 digits"));
                    else if (strTelNumber.StartsWith("0"))
                        context.AddFailure(context.Localize("The phone number format is invalid"));
                }
            });
        }

        static async Task<object> GetValue<TModel>(TModel model, MemberExpression expr, IServiceProvider provider)
        {
            var str = expr.ToString();
            str = str.Substring(str.IndexOf('.') + 1);
            var type = typeof(TModel);
            var array = str.Split('.');
            if (array.Length == 1)
                return model.GetMyValue(str);
            var info = type.GetProperty(array[0]);
            if (info.PropertyType.IsNullableType())
                return model.GetMyValue(array[0]);
            var attr = info.GetCustomAttribute<ForeignKeyAttribute>();
            if (attr == null)
                throw new CaspianException("Not implemented");
            var fkId = model.GetMyValue(attr.Name);
            Expression conditionExpr = null;
            var param = Expression.Parameter(info.PropertyType, "t");
            if (fkId != null)
            {
                conditionExpr = Expression.Property(param, info.PropertyType.GetPrimaryKey());
                conditionExpr = Expression.Equal(conditionExpr, Expression.Constant(fkId));
                conditionExpr = Expression.Lambda(conditionExpr, param);
            }
            Expression memberExpr = param.CreateMemberExpresion(str.Substring(str.IndexOf('.') + 1));
            var selectExpr = Expression.Lambda(memberExpr, param);
            var serviceType = typeof(BaseService<>).MakeGenericType(info.PropertyType);
            var service = Activator.CreateInstance(serviceType, provider) as IBaseService;
            var query = service.GetAllRecords();
            if (conditionExpr != null)
                query = query.Where(conditionExpr);
            var result = await query.Select(selectExpr).ToDynamicListAsync(selectExpr.ReturnType);
            return result.FirstOrDefault();
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> UniqueAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            string errorMessage) where TModel: class
        {
            return ruleBuilder.UniqueAsync(null, null, null, errorMessage);
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> UniqueAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Expression<Func<TModel, object>> expr1, string errorMessage) where TModel: class
        {
            return ruleBuilder.UniqueAsync(expr1, null, null, errorMessage);
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> UniqueAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Expression<Func<TModel, object>> expr1, Expression<Func<TModel, object>> expr2, string errorMessage) where TModel: class
        {
            return ruleBuilder.UniqueAsync(expr1, expr2, null, errorMessage);
        }

        static async Task<Expression> CreateExpression<TModel>(ParameterExpression param, TModel model, Expression expr, IServiceProvider provider)
        {
            if (expr == null)
                return null;
            if (expr.NodeType == ExpressionType.Lambda)
                expr = (expr as LambdaExpression).Body;
            if (expr.NodeType == ExpressionType.Convert)
                expr = (expr as UnaryExpression).Operand;
            var info = (expr as MemberExpression).Member as PropertyInfo;
            if (info.PropertyType.IsNullableType())
                expr = Expression.Property(expr, "Value");
            var value = await GetValue<TModel>(model, expr as MemberExpression, provider);
            if (value != null)
                return Expression.Equal(param.ReplaceParameter(expr), Expression.Constant(value));
            return null;
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> UniqueAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder, 
            Expression<Func<TModel, object>> expr1, Expression<Func<TModel, object>> expr2,
            Expression<Func<TModel, object>> expr3, string errorMessage) where TModel:class
        {
            return ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                if (value == null)
                    return;
                var model = context.InstanceToValidate;
                
                var provider = (IServiceProvider)context.RootContextData["__ServiceProvider"];
                var param = Expression.Parameter(typeof(TModel), "t");
                var path = context.PropertyPath;
                if (context.PropertyChain.Count > 0)
                    path = path.Substring(context.PropertyChain.ToString().Length + 1);
                Expression expr = param.CreateMemberExpresion(path);
                Expression left = await CreateExpression(param, model, expr, provider);
                var tempExpr = await CreateExpression(param, model, expr1, provider);
                if (tempExpr != null)
                {
                    if (left == null)
                        left = tempExpr;
                    else
                        left = Expression.And(left, tempExpr);
                }
                tempExpr = await CreateExpression(param, model, expr2, provider);
                if (tempExpr != null)
                {
                    if (left == null)
                        left = tempExpr;
                    else
                        left = Expression.And(left, tempExpr);
                }
                tempExpr = await CreateExpression(param, model, expr3, provider);
                if (tempExpr != null)
                {
                    if (left == null)
                        left = tempExpr;
                    else
                        left = Expression.And(left, tempExpr);
                }
                var pKey = typeof(TModel).GetPrimaryKey();
                if (!pKey.GetValue(model).Equals(0))
                {
                    Expression keyExpr = Expression.Property(param, pKey);
                    keyExpr = Expression.NotEqual(keyExpr, Expression.Constant(pKey.GetValue(model)));
                    left = Expression.And(left, keyExpr);
                }
                var isValid = false;
                Expression<Func<TModel, bool>> lambda = Expression.Lambda(left, param) as Expression<Func<TModel, bool>>;
                if (context.RootContextData.ContainsKey("__ServiceScopeFactory"))
                {
                    using var scope = ((IServiceScopeFactory)context.RootContextData["__ServiceScopeFactory"])
                        .CreateScope();
                    var service = scope.GetService<BaseService<TModel>>();
                    isValid = !await service.GetAll().AnyAsync(lambda);
                }
                var service1 = provider.GetService<IBaseService<TModel>>();
                isValid = !await service1.GetAll().AnyAsync(lambda);
                if (!isValid)
                    context.AddFailure(context.Localize(errorMessage));
            });
        }

        public static void CheckForeignKeyOnRemove<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder)
        {
            ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                PropertyInfo detailsProperty = null, details1Property = null;
                if (context.RootContextData.ContainsKey("__DetailsProperty"))
                    detailsProperty = context.RootContextData["__DetailsProperty"] as PropertyInfo;
                if (context.RootContextData.ContainsKey("__Details1Property"))
                    details1Property = context.RootContextData["__Details1Property"] as PropertyInfo;
                foreach (var info in typeof(TModel).GetProperties())
                {
                    if (info.PropertyType.IsEnumerableType() && info.PropertyType != typeof(string) && info.PropertyType != typeof(byte[]))
                    {
                        var attr = info.GetCustomAttribute<CheckOnDeleteAttribute>();
                        if (attr == null)
                            throw new CaspianException("Error: On type " + info.DeclaringType.Name + " property " + info.Name + " must has CheckOnDelete Attribute", 5);
                        if (!attr.Check)
                            continue;
                        if (info == detailsProperty || info == details1Property)
                            continue;
                        var type = info.PropertyType.GetGenericArguments()[0];
                        var key = type.GetPrimaryKey();
                        var foreignKey = key.GetCustomAttribute<ForeignKeyAttribute>();
                        if (foreignKey != null)
                        {
                            type = type.GetProperty(foreignKey.Name).PropertyType;
                        }
                        else
                        {
                            var serviceType = typeof(IBaseService<>).MakeGenericType(type);
                            var provider = (IServiceProvider)context.RootContextData["__ServiceProvider"];
                            var service = provider.GetService(serviceType) as IBaseService;
                            ParameterExpression paramExpr = null;
                            Expression expr = null;
                            var inverseProperty = info.GetCustomAttribute<InversePropertyAttribute>()?.Property;
                            var info1 = type.GetForeignKey(typeof(TModel), inverseProperty);
                            if (service == null)
                            {
                                var pKeyName = type.GetPrimaryKey().Name;
                                var oneToOne = type.GetProperties().SingleOrDefault(t => t.GetCustomAttribute<ForeignKeyAttribute>()?.Name == pKeyName);
                                if (oneToOne != null)
                                {
                                    serviceType = typeof(IBaseService<>).MakeGenericType(oneToOne.PropertyType);
                                    service = provider.GetService(serviceType) as IBaseService;
                                }
                                if (service == null)
                                    throw new CaspianException($"Service of Type IBaseService<{(oneToOne?.PropertyType ?? type).Name}> not injected");
                                paramExpr = Expression.Parameter(oneToOne.PropertyType, "t");
                                var info2 = oneToOne.PropertyType.GetProperties().Single(t => t.PropertyType == type);
                                expr = Expression.Property(paramExpr, info2);
                                expr = Expression.Property(expr, info1);
                            }
                            else
                            {
                                paramExpr = Expression.Parameter(type, "t");
                                expr = Expression.Property(paramExpr, info1);
                            }

                            
                            if (info1.PropertyType.IsNullableType())
                                expr = Expression.Property(expr, "Value");
                            expr = Expression.Equal(expr, Expression.Constant(value));
                            var lambda = Expression.Lambda(expr, paramExpr);

                            var hasDetails = await service.GetAllRecords().Where(lambda).OfType<object>().AnyAsync();
                            if (hasDetails)
                            {
                                context.AddFailure(context.Localize(attr.ErrorMessage));
                                break;
                            }
                        }
                    }
                }
            });
        }

        public static void CheckDate<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder, PropertyInfo info)
        {
            ruleBuilder.Custom((value, context) =>
            {
                if (value != null)
                {
                    var type = value.GetType().GetUnderlyingType();
                    DateOnly date = type == typeof(DateTime) ? Convert.ToDateTime(value).ToDateOnly() : (DateOnly)(value as object);
                    if (date.Year < 1000)
                    {
                        var attr = info.GetCustomAttribute<DisplayNameAttribute>();
                        var name = context.Localize(attr?.DisplayName ?? info.Name);
                        context.AddFailure(context.Localize("Please specify the {0}", name));
                    }
                }
            });
        }

        public static void CheckEnum<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder, PropertyInfo info)
        {
            ruleBuilder.Custom((value, context) =>
            {
                if (value != null)
                {
                    bool isValid = false, isBitwise = false; 
                    var tempValue = Convert.ToInt64(value);
                    if (Enum.IsDefined(info.PropertyType, value))
                        isValid = true;
                    else
                    {
                        var attr = info.PropertyType.GetUnderlyingType().GetCustomAttribute<EnumTypeAttribute>();
                        isBitwise = attr?.IsBitwise == true;
                        if (isBitwise)
                        {
                            var fields = info.PropertyType.GetFields().Where(t => !t.IsSpecialName);
                            var max = Convert.ToInt64(fields.Max(t => t.GetValue(null)));
                            if (tempValue >= 0 && tempValue < 2 * max)
                                isValid = true;
                        }
                    }
                    if (!isValid)
                    {
                        var attr = info.GetCustomAttribute<DisplayNameAttribute>();
                        var name = context.Localize(attr?.DisplayName ?? info.Name);
                        string message = null;
                        if (tempValue == 0)
                        {
                            if (!isBitwise)
                                message = attr == null ? context.Localize("Please specify the value of the {0} field", name)
                                    : context.Localize("Please specify the {0}", name);
                        }
                        else
                            message = context.Localize("The value {0} is invalid for {1}", tempValue, info.PropertyType.Name);
                        if (message != null)
                            context.AddFailure(message);
                    }
                }
            });
        }

        public static void CheckForeignKeyAsync<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder, PropertyInfo info, PropertyInfo infoId) where TModel : class
        {
            ruleBuilder.CustomAsync(async (value, context, token) =>
            {
                if (value != null)
                {
                    var displayAttr = info.GetCustomAttribute<DisplayNameAttribute>() ?? infoId.GetCustomAttribute<DisplayNameAttribute>();
                    var name = context.Localize(displayAttr?.DisplayName ?? infoId.Name);
                    string message = null;
                    if (Convert.ToInt32(value) <= 0)
                    {
                        var flag = false;
                        if (context.RootContextData.ContainsKey("__MasterId") && context.RootContextData.ContainsKey("__MasterType"))
                        {
                            var masterId = Convert.ToInt32(context.RootContextData["__MasterId"]);
                            var masterType = context.RootContextData["__MasterType"] as Type;
                            if (masterId <= 0)
                            {
                                var masterInfo = typeof(TModel).GetProperties().SingleOrDefault(t => t.PropertyType == masterType);
                                if (masterInfo != null && masterInfo == info)
                                    flag = true;
                            }
                        }
                        if (!flag)
                            message = context.Localize("Please specify the {0}", name);
                    }
                    else
                    {
                        bool result = false;
                        if (context.RootContextData.ContainsKey("__ServiceScopeFactory"))
                        {
                            using var scope = ((IServiceScopeFactory)context.RootContextData["__ServiceScopeFactory"]).CreateScope();
                            var serviceType = typeof(IBaseService<>).MakeGenericType(info.PropertyType);
                            var service = scope.ServiceProvider.GetService(serviceType) as IBaseService;
                            result = await service.AnyAsync(Convert.ToInt32(value));
                        }
                        else
                        {
                            var provider = (IServiceProvider)context.RootContextData["__ServiceProvider"];
                            var serviceType = typeof(IBaseService<>).MakeGenericType(info.PropertyType);
                            var service = provider.GetService(serviceType) as IBaseService;
                            result = await service.AnyAsync(Convert.ToInt32(value));
                        }
                        if (!result)
                            message = context.Localize("There is no {0} with ID {1}", name, value);
                    }
                    if (message.HasValue())
                        context.AddFailure(message);
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, string> CallNumber<TModel>(this IRuleBuilder<TModel, string> ruleBuilder)
        {
            return ruleBuilder.Custom((callNumber, context) =>
            {
                if (callNumber != null)
                {
                    var strCallNumber = callNumber.ToString();
                    if (strCallNumber.Length != 11 || !strCallNumber.StartsWith("0"))
                        context.AddFailure(context.Localize("The phone number must be 11 digits and start with 0"));
                }
            });
        }

        public static IRuleBuilderOptionsConditions<TModel, TProperty> Unless<TModel, TProperty>(this IRuleBuilder<TModel, TProperty> ruleBuilder,
            Expression<Func<TModel, bool>> expression, string message)
        {
            return ruleBuilder.Custom((value, context) =>
            {
                if (!expression.Compile().Invoke((TModel)context.InstanceToValidate))
                    context.AddFailure(context.Localize(message));
            });
        }


    }
}
