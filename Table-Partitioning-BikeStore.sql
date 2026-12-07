-- 1 فحص جدول الطلبات     
SELECT order_id, order_date, customer_id, order_status
FROM sales.orders
ORDER BY order_date;
GO
-- 2 معرفه نطاق التواريخ الموجوده فعليا في الجدول
SELECT MIN(order_date) AS First_Order_Date, MAX(order_date) AS Last_Order_Date,
       COUNT(*) AS Total_Orders
FROM sales.orders;
GO
-- 3 فحص ملفات قاعده البيانات
SELECT name, type_desc, physical_name
FROM sys.database_files;
GO
-- 4 FILEGROUPS انشاء ال 
ALTER DATABASE BikeStores
ADD FILEGROUP FG_Orders_2016;
GO
ALTER DATABASE BikeStores
ADD FILEGROUP FG_Orders_2017;
GO
ALTER DATABASE BikeStores
ADD FILEGROUP FG_Orders_2018;
GO
-- 5 FileGroup لكل Data File اضافه 
ALTER DATABASE BikeStores
    ADD FILE (NAME = N'Orders_2016_Data1', FILENAME = N'C:\SQLData\Orders_2016_Data1.ndf',
              SIZE = 5MB, FILEGROWTH = 5MB) TO FILEGROUP FG_Orders_2016;
GO
ALTER DATABASE BikeStores
    ADD FILE (NAME = N'Orders_2017_Data1', FILENAME = N'C:\SQLData\Orders_2017_Data1.ndf',
              SIZE = 5MB, FILEGROWTH = 5MB) TO FILEGROUP FG_Orders_2017;
GO
ALTER DATABASE BikeStores
    ADD FILE (NAME = N'Orders_2018_Data1', FILENAME = N'C:\SQLData\Orders_2018_Data1.ndf',
              SIZE = 5MB, FILEGROWTH = 5MB) TO FILEGROUP FG_Orders_2018
GO
-- 6 للتحقق
SELECT fg.name AS FileGroup_Name, df.name AS DataFile_Name, df.physical_name 
FROM sys.filegroups fg 
JOIN sys.database_files df
ON fg.data_space_id = df.data_space_id;
GO
-- 7 PARTITION FUNCTION انشاء ال                   
CREATE PARTITION FUNCTION pf_Orders_by_date (DATE)
AS RANGE RIGHT
FOR VALUES ('2017-1-1','2018-1-1');
GO
-- 8 PARTITION FUNCTION التحقق من 
SELECT name, type_desc, boundary_value_on_right
FROM sys.partition_functions
WHERE name = 'pf_Orders_by_date';
GO
-- 9 لعرض الحدود
SELECT boundary_id, value
FROM sys.partition_range_values
WHERE function_id = (SELECT function_id FROM sys.partition_functions
                     WHERE name = 'pf_Orders_by_date');
GO
-- 10 PARTITION SCHEME انشاء ال 
CREATE PARTITION SCHEME ps_Orders_by_Date
AS PARTITION pf_Orders_by_date
TO (FG_Orders_2016, FG_Orders_2017, FG_Orders_2018);   
GO
-- 11 PARTITIONED TABLE انشاء ال 
CREATE TABLE sales.Orders_Partition_Lab (
  Order_id INT NOT NULL,
  Customer_id INT NOT NULL,
  Order_status TINYINT NOT NULL,
  Order_date DATE NOT NULL,
  Required_date DATE NOT NULL,
  Shipped_date DATE NULL,
  Store_id INT NOT NULL,
  Staff_id INT NOT NULL,
  CONSTRAINT PK_Orders_Partition_Lab PRIMARY KEY NONCLUSTERED (Order_id, Order_date) ON [PRIMARY])
  ON ps_orders_by_date(Order_date);
  GO
-- 12 متوافقا مع التقسيم CLUSTERED INDEX ننشئ 
CREATE CLUSTERED INDEX CX_Orders_Partition_Lab
ON sales.Orders_Partition_Lab (Order_date, Order_id)
ON ps_orders_by_date(Order_date);
GO
-- 13 ادخال البيانات الى الجدول
INSERT INTO sales.Orders_Partition_Lab (Order_id, Customer_id, Order_status, Order_date, 
            Required_date, Shipped_date, Store_id, Staff_id)
SELECT order_id, customer_id, order_status,order_date, Required_date, Shipped_date,
       Store_id, Staff_id
FROM sales.orders;
GO
-- 14 فحص توزيع البيانات
SELECT $PARTITION.pf_orders_by_date(order_date) AS PartitionNumber, COUNT(*) AS Total_Orders
FROM sales.Orders_Partition_Lab
GROUP BY $PARTITION.pf_orders_by_date(order_date)
ORDER BY PartitionNumber;
GO
-- 15 اختبار الاستعلامات على الجدول المقسم
SELECT * FROM sales.Orders_Partition_Lab
WHERE Order_date >= '2017-1-1' AND Order_date < '2018-1-1'
GO
-- 16 فحص الفهارس الموجوده على الجدول ومواقعها
SELECT i.name AS Index_Name, i.type_desc, ds.name AS Data_Space_Name
FROM sys.indexes i
JOIN sys.data_spaces ds
    ON i.data_space_id = ds.data_space_id
WHERE i.object_id = OBJECT_ID('sales.Orders_Partition_Lab');
GO






