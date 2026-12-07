-- Sample data, part 2: engine definitions in cmn that the Demo module's Engine and System Management pages list.
--   * Report groups: the three report methods that exist in Demo.Service (ProductService.GetReportProducts,
--     CustomerService.GetCustomer, OrderDetailService.GetReportOrderDetails).
--   * Workflow groups, each with a data model, its fields and the options of its multiple-choice fields.
--   * Fonts offered to the report designer: fonts that ship with Windows (the Font page lists installed fonts).
-- Left empty on purpose: reports (need designer .mrt files), rules and tokens, workflows and their diagrams,
-- form layouts and controls. That data comes from the designers, and hand-written rows could break them.
-- Runs only while all of the tables below are empty.
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM cmn.ReportGroups) OR EXISTS (SELECT 1 FROM cmn.WorkflowGroups) OR EXISTS (SELECT 1 FROM cmn.DataModels)
   OR EXISTS (SELECT 1 FROM cmn.DataModelFields) OR EXISTS (SELECT 1 FROM cmn.DataModelOptions) OR EXISTS (SELECT 1 FROM cmn.Fonts)
BEGIN
    PRINT 'Engine definitions already exist; sample data skipped.';
    RETURN;
END;
BEGIN TRANSACTION;

-- SubSystem / SubsystemKind: 2 = Demo
SET IDENTITY_INSERT cmn.ReportGroups ON;
INSERT cmn.ReportGroups (Id, Title, SubSystem, NameSpace, ClassTitle, MethodName, [Disable], Descript) VALUES
    (1, N'Products', 2, N'Demo.Service', N'ProductService', N'GetReportProducts', 0, N'Menu items with categories and prices'),
    (2, N'Customers', 2, N'Demo.Service', N'CustomerService', N'GetCustomer', 0, N'Customers with their contact details'),
    (3, N'Order details', 2, N'Demo.Service', N'OrderDetailService', N'GetReportOrderDetails', 0, N'Order lines with quantities and amounts');
SET IDENTITY_INSERT cmn.ReportGroups OFF;

SET IDENTITY_INSERT cmn.WorkflowGroups ON;
INSERT cmn.WorkflowGroups (Id, Title, SubsystemKind, Description) VALUES
    (1, N'Leave Requests', 2, N'Employee leave request and approval'),
    (2, N'Purchase Requests', 2, N'Purchase request review and approval'),
    (3, N'Expense Claims', 2, N'Employee expense reimbursement'),
    (4, N'Customer Complaints', 2, N'Complaint registration and follow-up');
SET IDENTITY_INSERT cmn.WorkflowGroups OFF;

-- Name must be a valid identifier and, like Title, unique (DataModelService).
SET IDENTITY_INSERT cmn.DataModels ON;
INSERT cmn.DataModels (Id, Name, Title, WorkflowGroupId, Description) VALUES
    (1, N'LeaveRequest', N'Leave request', 1, N'Leave request submitted by an employee'),
    (2, N'PurchaseRequest', N'Purchase request', 2, N'Goods or services requested by a department'),
    (3, N'ExpenseClaim', N'Expense claim', 3, N'Costs an employee paid and wants refunded'),
    (4, N'CustomerComplaint', N'Customer complaint', 4, N'Complaint received from a customer');
SET IDENTITY_INSERT cmn.DataModels OFF;

-- FieldType (DataModelFieldType): 1 String, 2 Date, 3 Time, 4 DateAndTime, 5 Integer, 6 Decimal, 7 MultiOptions, 8 Relational.
-- A field has either a FieldType or an EntityFullName; Title and FieldName are unique per data model.
SET IDENTITY_INSERT cmn.DataModelFields ON;
INSERT cmn.DataModelFields (Id, DataModelId, EntityFullName, FieldType, Title, FieldName, EntityTypeId, IsDetails) VALUES
    (1, 1, NULL, 7, N'Leave type', N'LeaveType', NULL, 0),
    (2, 1, NULL, 2, N'Start date', N'StartDate', NULL, 0),
    (3, 1, NULL, 2, N'End date', N'EndDate', NULL, 0),
    (4, 1, NULL, 5, N'Days', N'Days', NULL, 0),
    (5, 1, NULL, 1, N'Reason', N'Reason', NULL, 0),
    (6, 2, NULL, 1, N'Item description', N'ItemDescription', NULL, 0),
    (7, 2, NULL, 5, N'Quantity', N'Quantity', NULL, 0),
    (8, 2, NULL, 6, N'Estimated price', N'EstimatedPrice', NULL, 0),
    (9, 2, NULL, 7, N'Priority', N'Priority', NULL, 0),
    (10, 2, NULL, 2, N'Needed by', N'NeededBy', NULL, 0),
    (11, 3, NULL, 7, N'Expense type', N'ExpenseType', NULL, 0),
    (12, 3, NULL, 6, N'Amount', N'Amount', NULL, 0),
    (13, 3, NULL, 2, N'Expense date', N'ExpenseDate', NULL, 0),
    (14, 3, NULL, 1, N'Description', N'Description', NULL, 0),
    (15, 4, NULL, 1, N'Customer name', N'CustomerName', NULL, 0),
    (16, 4, NULL, 4, N'Received at', N'ReceivedAt', NULL, 0),
    (17, 4, NULL, 7, N'Category', N'Category', NULL, 0),
    (18, 4, NULL, 1, N'Details', N'Details', NULL, 0);
SET IDENTITY_INSERT cmn.DataModelFields OFF;

-- Options of the multiple-choice fields. Title and Name are unique across all options (DataModelOptionService).
SET IDENTITY_INSERT cmn.DataModelOptions ON;
INSERT cmn.DataModelOptions (Id, FieldId, Title, Name) VALUES
    (1, 1, N'Annual leave', N'AnnualLeave'), (2, 1, N'Sick leave', N'SickLeave'),
    (3, 1, N'Unpaid leave', N'UnpaidLeave'), (4, 1, N'Hourly leave', N'HourlyLeave'),
    (5, 9, N'Low', N'LowPriority'), (6, 9, N'Normal', N'NormalPriority'), (7, 9, N'Urgent', N'UrgentPriority'),
    (8, 11, N'Travel', N'Travel'), (9, 11, N'Meals', N'Meals'),
    (10, 11, N'Accommodation', N'Accommodation'), (11, 11, N'Office supplies', N'OfficeSupplies'),
    (12, 17, N'Food quality', N'FoodQuality'), (13, 17, N'Delivery delay', N'DeliveryDelay'),
    (14, 17, N'Wrong order', N'WrongOrder'), (15, 17, N'Staff behavior', N'StaffBehavior');
SET IDENTITY_INSERT cmn.DataModelOptions OFF;

SET IDENTITY_INSERT cmn.Fonts ON;
INSERT cmn.Fonts (Id, Name) VALUES
    (1, N'Arial'), (2, N'Calibri'), (3, N'Cambria'), (4, N'Consolas'), (5, N'Courier New'),
    (6, N'Georgia'), (7, N'Segoe UI'), (8, N'Tahoma'), (9, N'Times New Roman'), (10, N'Verdana');
SET IDENTITY_INSERT cmn.Fonts OFF;

COMMIT TRANSACTION;
