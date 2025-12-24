-- ============================================================
-- GreenTrack Database Creation & Setup
-- Author: Sasindu Sachintha
-- Description: Environmental monitoring system
-- ============================================================

-- 0. Drop Database if Exists
-- Safely drop database if it exists by forcing all connections to close
IF DB_ID('GreenTrack') IS NOT NULL
BEGIN
    ALTER DATABASE GreenTrack SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE GreenTrack;
END
GO

-- 1. Create the GreenTrack database
CREATE DATABASE GreenTrack;
GO  -- End of batch

USE GreenTrack;
GO

-- =============================================
-- 2. SCHEMA DEFINITION 
-- =============================================

-- 2.1 User_Type: Stores types of users and permission levels
CREATE TABLE User_Type(
  User_Type_ID INT IDENTITY (1,1) PRIMARY KEY,
  User_Type_Name VARCHAR(100) NOT NULL,
  Permission_Level VARCHAR(50) NOT NULL
);
GO

-- 2.2 Sensor_Type: Stores different sensor types and units
CREATE TABLE Sensor_Type(
  Sensor_Type_ID INT IDENTITY(1,1) PRIMARY KEY,
  Sensor_Type_Name VARCHAR (50) NOT NULL,
  Unit VARCHAR(20) NOT NULL
);
GO

-- 2.3 Event_Type: Stores types of environmental events
CREATE TABLE Event_Type(
  Event_Type_ID INT IDENTITY(1,1) PRIMARY KEY,
  Event_Type_Name VARCHAR(100) NOT NULL
);
GO

-- 2.4 Location: Stores location details
CREATE TABLE Location (
  Location_ID INT IDENTITY(1,1) PRIMARY KEY,    -- IDENTITY is used to automatically assign unique, incrementing IDs to simplify record insertion and guarantee uniqueness as the primary key.
  Location_Name VARCHAR(100) NOT NULL,
  City_District VARCHAR(100) NOT NULL,
  Latitude DECIMAL(9,6) NOT NULL,   -- Latitude: 9 total digits, 6 after decimal, allows precise geographic coordinates.
  Longitude DECIMAL(9,6) NOT NULL,
  Population_Density INT NOT NULL,
  UNIQUE(Location_Name, City_District) -- Ensure no two locations have the same Name in the same City_District
 );
 GO

-- 2.5 User: Stores system users
 CREATE TABLE [User](   -- Used [User] with brackets because USER is a reserved keyword in SQL Server. 
  User_ID INT IDENTITY(1,1) PRIMARY KEY,
  User_Type_ID INT NOT NULL,
  User_Name VARCHAR(100) NOT NULL,
  [Description] VARCHAR(500) NOT NULL,
  CONSTRAINT FK_User_User_Type FOREIGN KEY (User_Type_ID) REFERENCES User_Type(User_Type_ID)
  ON DELETE CASCADE   -- ON DELETE CASCADE ensures that if a User_Type is deleted, all Users referencing that User_Type will also be automatically deleted.
);
GO

-- 2.6 User_Phone: Stores user phone numbers
CREATE TABLE User_Phone(
  User_ID INT NOT NULL,
  Phone VARCHAR(15) NOT NULL,
  CONSTRAINT PK_User_Phone PRIMARY KEY (User_ID,Phone),  -- User_ID and Phone together form the primary key
  CONSTRAINT FK_User_Phone_User FOREIGN KEY (User_ID) REFERENCES [User](User_ID)
  ON DELETE CASCADE
);

-- This constraint ensures that the Phone column contains only digits
-- and the length is between 10 and 15 characters.
ALTER TABLE User_Phone
ADD CONSTRAINT CHK_Phone_Format
CHECK (LEN(Phone) BETWEEN 10 AND 15 AND Phone NOT LIKE '%[^0-9]%');
GO

-- 2.7 Sensor: Stores sensors info
CREATE TABLE Sensor(
  Sensor_ID INT IDENTITY (1,1) PRIMARY KEY,
  Sensor_Name VARCHAR (100) NOT NULL,
  Status VARCHAR(20) NOT NULL DEFAULT 'Active' CHECK(Status IN ('Active','Inactive')),
  Location_ID INT NOT NULL,
  Sensor_Type_ID INT NOT NULL,
  Pollutant_Monitored  VARCHAR(50) NOT NULL,
  Installation_Date DATE NOT NULL,
  CONSTRAINT FK_Sensor_Location FOREIGN KEY (Location_ID) REFERENCES Location(Location_ID),  -- I used the CONSTRAINT keyword to explicitly name this foreign key,
  CONSTRAINT FK_Sensor_Sensor_Type FOREIGN KEY (Sensor_Type_ID) REFERENCES Sensor_Type(Sensor_Type_ID)  -- FK_Sensor_Sensor_Type: Ensures each sensor references a valid Sensor_Type, maintaining referential integrity between Sensor and Sensor_Type tables.
);
GO

-- 2.8 Environmental_Event: Stores environmental events
CREATE TABLE Environmental_Event(
  Event_ID INT IDENTITY (1,1) PRIMARY KEY,
  Severity VARCHAR(10) NOT NULL,
  Detected_Time DATETIME NOT NULL,
  Location_ID INT NOT NULL,
  Event_Type_ID INT NOT NULL,
  CONSTRAINT FK_Environmental_Event_Location FOREIGN KEY(Location_ID) REFERENCES Location(Location_ID),
  CONSTRAINT FK_Environmental_Event_Event_Type_ID FOREIGN KEY(Event_Type_ID) REFERENCES Event_Type(Event_Type_ID)
);
GO

-- 2.9 Threshold: Stores warning levels for sensors
CREATE TABLE Threshold(
  Threshold_ID INT IDENTITY(1,1) PRIMARY KEY,
  Sensor_Type_ID INT NOT NULL,
  Parameter_Name VARCHAR(100) NOT NULL,
  Warning_Level DECIMAL(10,2) NOT NULL,
  [Status] VARCHAR(20) NOT NULL
     CHECK([Status] IN ('Normal', 'Warning', 'Critical')),
  CONSTRAINT FK_Threshold_Sensor_Type_ID FOREIGN KEY (Sensor_Type_ID) REFERENCES Sensor_Type(Sensor_Type_ID)
);

-- Ensures that for each sensor type and parameter, there is only one row per status (Normal, Warning, Critical) to prevent duplicates
ALTER TABLE Threshold
ADD CONSTRAINT UQ_Threshold_Sensor_Parameter_Status
UNIQUE (Sensor_Type_ID, Parameter_Name, Status);
GO


-- 2.10 Login: Stores user login credentials
CREATE TABLE [Login](
  Login_ID INT IDENTITY(1,1) PRIMARY KEY,
  User_ID INT NOT NULL,
  Login_Name VARCHAR(100) NOT NULL,
  Password_Hash VARCHAR(255) NOT NULL,  -- Passwords are stored as hashes (not plain text) for security.
  Attempts INT DEFAULT 0,
  CONSTRAINT FK_Login_User_ID FOREIGN KEY (User_ID) REFERENCES [User](User_ID)
);
GO

-- 2.11 Environmental_Data: Stores sensor readings
CREATE TABLE Environmental_Data(
  Data_ID INT IDENTITY(1,1) PRIMARY KEY,
  Sensor_ID INT NOT NULL,
  Pollutant_Value DECIMAL(10,2) NOT NULL,
  Recorded_Time DATETIME NOT NULL,
  CONSTRAINT FK_Environmental_Data_Sensor FOREIGN KEY (Sensor_ID) REFERENCES Sensor(Sensor_ID)
);
GO

-- 2.12 Reports: Stores reports created by users
CREATE TABLE Reports(
  Report_ID INT IDENTITY(1,1) PRIMARY KEY,
  User_ID INT NOT NULL,
  Report_Title VARCHAR(100) NOT NULL,
  [Description] VARCHAR(100) NOT NULL,
  [Date] DATE NOT NULL,
  CONSTRAINT FK_Reports_User FOREIGN KEY (User_ID) REFERENCES [User](User_ID)
);

-- Increase Description column size from 100 to 500 characters
ALTER TABLE Reports
ALTER COLUMN [Description] VARCHAR(500) NOT NULL ;

-- Rename table from Reports to Report
EXEC sp_rename 'Reports' , 'Report' ; 
GO

-- 2.13 Action: Stores actions taken on events
CREATE TABLE [Action](
  Action_ID INT IDENTITY(1,1) PRIMARY KEY,
  Event_ID INT NOT NULL,
  User_ID INT NOT NULL,
  Action_Name VARCHAR(100) NOT NULL,
  Status VARCHAR(20) NOT NULL
      CHECK(Status IN ('Planned', 'In Progress', 'Completed', 'On Hold', 'Cancelled', 'Failed')),
  [Date] DATE NOT NULL,
  CONSTRAINT FK_Action_Environmental_Event FOREIGN KEY (Event_ID) REFERENCES Environmental_Event(Event_ID),
  CONSTRAINT FK_Action_User FOREIGN KEY (User_ID) REFERENCES [User](User_ID)
);

-- Add a default value to Status column
ALTER TABLE [Action]
ADD CONSTRAINT DF_Status_Default
DEFAULT 'Planned' FOR Status;
GO


-- 2.14 Sensor_Maintenance: Stores maintenance info of sensors
CREATE TABLE Sensor_Maintenance(
  Maintenance_ID INT IDENTITY(1,1) PRIMARY KEY,
  Sensor_ID INT NOT NULL,
  User_ID INT NOT NULL,
  [Status] VARCHAR(20) NOT NULL
    CHECK ([Status] IN ('Scheduled', 'In Progress', 'Completed', 'On Hold', 'Cancelled')),
  [Description] VARCHAR(200),
  [Date] DATE NOT NULL,
  CONSTRAINT FK_Sensor_Maintenance_Sensor_ID FOREIGN KEY (Sensor_ID) REFERENCES Sensor(Sensor_ID),
  CONSTRAINT FK_Sensor_Maintenance_User_ID FOREIGN KEY (User_ID) REFERENCES [User](User_ID)
);
GO

-- 2.15 Alert: Stores alerts sent to users
CREATE TABLE Alert(
  Alert_ID INT IDENTITY(1,1) PRIMARY KEY,
  User_ID INT NOT NULL,
  Threshold_ID INT NOT NULL,
  [Message] VARCHAR(100) NOT NULL,
  [Description] VARCHAR(200) NOT NULL,
  CONSTRAINT FK_Alert_User_ID FOREIGN KEY (User_ID) REFERENCES [User](User_ID),
  CONSTRAINT FK_Alert_Threshold_ID FOREIGN KEY (Threshold_ID) REFERENCES [Threshold](Threshold_ID)
);
GO


-- ===========================
-- 3. Insert Initial Data
-- ===========================

-- Insert records into User_Type
INSERT INTO User_Type( User_Type_Name, Permission_Level)   -- We do not insert User_Type_ID because it is an IDENTITY column; SQL Server automatically generates it.
  VALUES
  ('Admin' , 'Full'),      -- System administrators
  ('Citizen', 'Low'),
  ('Public Servant','Medium'),
  ('Environemental Group','High');
  GO

-- Insert records into Sensor_Type
INSERT INTO Sensor_Type(Sensor_Type_Name, Unit)
  VALUES
  ('Waste Management','Kg'),
  ('Temperature','°C'),
  ('Water Pollution','ppm'),
  ('Air Quality','AQI');
  GO

 -- Insert records into Event_Type
 INSERT INTO Event_Type(Event_Type_Name)
  VALUES
  ('Pollution Spike'),
  ('Hazardous Material Leak'),
  ('Temperature Alert'),
  ('Excess waste accumulation');
  GO

-- Insert records into Location
INSERT INTO Location(Location_Name, City_District, Latitude, Longitude, Population_Density)
  VALUES
  ('Colombo Fort', 'Colombo', 6.9271, 79.8612, 25000),
  ('Dehiwala', 'Colombo', 6.8418, 79.8610, 18000),
  ('Galle Face Green', 'Colombo', 6.9270, 79.8480, 20000),
  ('Bambalapitiya', 'Colombo', 6.9138, 79.8515, 15000),
  ('Wellawatte', 'Colombo', 6.9000, 79.8580, 17000),
  ('Mount Lavinia', 'Colombo', 6.8450, 79.8650, 14000),
  ('Kollupitiya', 'Colombo', 6.9140, 79.8480, 16000),
  ('Kotahena', 'Colombo', 6.9540, 79.8610, 13000),  
  ('Borella', 'Colombo', 6.9275, 79.8640, 12000),
  ('Pettah', 'Colombo', 6.9400, 79.8590, 20000),
  ('Narahenpita', 'Colombo', 6.9278, 79.8670, 15000),
  ('Cinnamon Gardens', 'Colombo', 6.9235, 79.8570, 18000),
  ('Rajagiriya', 'Colombo', 6.9170, 79.9330, 17000),
  ('Thimbirigasyaya', 'Colombo', 6.9065, 79.8720, 16000),
  ('Dematagoda', 'Colombo', 6.9360, 79.8790, 14000);
  GO

-- Insert records into User
INSERT INTO [User](User_Type_ID, User_Name, Description)
  VALUES
  (1, 'Malsha Perera', 'System administrator'),
  (1, 'Dinesh Fernando', 'System administrator'),
  (2, 'Supun Jayasinghe', 'Citizen using system for air quality updates'),
  (2, 'Nadeesha Silva', 'Citizen tracking local environmental events'),
  (2, 'Chamara Wickramasinghe', 'Citizen reporting waste issues'),
  (3, 'Ravindra De Silva', 'Public servant monitoring river pollution'),
  (3, 'Anushka Kumara', 'Public servant overseeing environmental sensors'),
  (4, 'Sachintha Rajapaksa', 'Environmental group member'),
  (4, 'Priyanka Senanayake', 'Environmental group volunteer'),
  (2, 'Tharindu Perera', 'Citizen checking temperature alerts'),
  (3, 'Nirosha Fernando', 'Public servant monitoring river pollution'),
  (2, 'Chamara Perera', 'Citizen checking temperature alerts'), 
  (2, 'Dulani Jayawardena', 'Citizen using system for water pollution updates'),
  (3, 'Roshan De Alwis', 'Public servant monitoring waste management'),
  (4, 'Sanduni Fernando', 'Environmental group member');
  GO

-- Insert records into User_Phone
INSERT INTO User_Phone(User_ID,Phone)
  VALUES
  (1, '0771234567'),
  (2, '0772345678'),
  (3, '0773456789'),
  (4, '0714567890'),
  (5, '0715678901'),
  (6, '0716789012'),
  (7, '0767890123'),
  (8, '0768901234'),
  (9, '0769012345'),
  (10, '0710123456'),
  (11, '0711234567'),
  (12, '0772345671'),
  (13, '0773456782'),
  (14, '0714567893'),
  (15, '0765678904');
  GO


-- Insert records into Sensor
INSERT INTO Sensor(Sensor_Name, Status, Location_ID, Sensor_Type_ID, Pollutant_Monitored, Installation_Date)
  VALUES
  ('AQ Sensor Colombo 1', 'Active', 1, 4, 'PM2.5', '2025-01-10'),             
  ('Water Sensor Dehiwala', 'Active', 2, 3, 'Turbidity', '2025-01-15'),      
  ('Temp Sensor Bambalapitiya', 'Active', 4, 2, 'Temperature', '2025-02-01'),
  ('Waste Sensor Galle Face', 'Active', 3, 1, 'Garbage Score', '2025-03-01'),
  ('AQ Sensor Kollupitiya', 'Active', 6, 4, 'PM2.5', '2025-03-15'),           
  ('Water Sensor Mount Lavinia', 'Active', 5, 3, 'Turbidity', '2025-02-10'),  
  ('Temp Sensor Wellawatte', 'Active', 7, 2, 'Temperature', '2025-03-20'),    
  ('Waste Sensor Borella', 'Active', 8, 1, 'Garbage Score', '2025-02-25'),   
  ('AQ Sensor Pettah', 'Active', 9, 4, 'PM2.5', '2025-03-05'),               
  ('Water Sensor Narahenpita', 'Active', 10, 3, 'Turbidity', '2025-03-10'),   
  ('Temp Sensor Cinnamon Gardens', 'Active', 11, 2, 'Temperature', '2025-01-25'),
  ('Waste Sensor Rajagiriya', 'Active', 12, 1, 'Garbage Score', '2025-02-15'),
  ('AQ Sensor Thimbirigasyaya', 'Active', 13, 4, 'PM2.5', '2025-02-20'),       
  ('Water Sensor Dematagoda', 'Active', 14, 3, 'Turbidity', '2025-03-12'),     
  ('Temp Sensor Mount Lavinia 2', 'Active', 6, 2, 'Temperature', '2025-03-18'); 
  GO

  -- Insert records into Environmental_Event
  INSERT INTO Environmental_Event(Severity, Detected_Time, Location_ID, Event_Type_ID)
   VALUES
   ('High','2025-09-01 08:00',1,2),
   ('Medium','2025-09-03 10:30',1,2),
   ('Low','2025-09-03 07:45',4,3),
   ('High','2025-09-04 11:00',5,1),
   ('Medium','2025-09-05 12:00',1,2),
   ('High','2025-09-06 14:30',2,1),
   ('Medium','2025-09-06 08:30',5,1),
   ('Medium','2025-09-07 15:00',1,2),
   ('High','2025-09-04 14:20',4,3),
   ('Medium','2025-09-05 16:00',5,4),
   ('Medium','2025-09-02 09:00',1,1), 
   ('High','2025-09-02 09:30',5,1),
   ('Low','2025-09-06 12:10',4,3),
   ('Medium','2025-09-08 13:30',8,4),
   ('Low','2025-09-09 08:50',4,3),
   ('High','2025-09-10 11:15',4,3),
   ('Medium','2025-09-11 15:05',1,2),
   ('High','2025-09-13 10:30',4,3),
   ('High','2025-09-03 10:00',1,2),
   ('Medium','2025-09-05 13:15',1,2),
   ('High','2025-09-06 14:00',2,1),
   ('Medium','2025-09-14 14:40',1,2);
   GO

-- Insert records into Threshold
INSERT INTO Threshold(Sensor_Type_ID, Parameter_Name, Warning_Level, Status)
  VALUES
  (4, 'PM2.5', 35.0, 'Warning'),        
  (4, 'PM2.5', 50.0, 'Critical'),       
  (3, 'Turbidity', 5.0, 'Warning'),    
  (3, 'Turbidity', 10.0, 'Critical'),   
  (2, 'Temperature', 35.0, 'Warning'),  
  (2, 'Temperature', 40.0, 'Critical'), 
  (4, 'PM10', 70.0, 'Warning'),         
  (4, 'PM10', 90.0, 'Critical'),        
  (1, 'Garbage Score', 3.0, 'Warning'), 
  (1, 'Garbage Score', 5.0, 'Critical'), 
  (4, 'PM2.5', 25.0, 'Normal'),         
  (3, 'Turbidity', 2.0, 'Normal'),     
  (2, 'Temperature', 30.0, 'Normal'),   
  (4, 'PM10', 50.0, 'Normal'),          
  (1, 'Garbage Score', 1.0, 'Normal');
  GO


-- Insert Login credentials for existing users
-- Using HASHBYTES to securely store passwords instead of plain text.
-- SHA2_256 is chosen as a strong hashing algorithm to protect user credentials.
INSERT INTO [Login](User_ID, Login_Name, Password_Hash, Attempts)
VALUES
-- Admin Users
(1, 'malsha_admin', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Admin@123')), 0),
(2, 'dinesh_admin', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Admin@456')), 0),

-- Citizen Users
(3, 'supun_citizen', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Citizen@123')), 0),
(4, 'nadeesha_citizen', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Citizen@456')), 0),
(5, 'chamara_citizen', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Citizen@789')), 0),
(10, 'tharindu_citizen', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Citizen@321')), 0),
(13, 'dulani_citizen', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Citizen@654')), 0),
(12, 'chamara2_citizen', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Citizen@987')), 0),

-- Public Servant Users
(6,  'ravindra_officer', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Officer@123')), 0),
(7, 'anushka_officer', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Officer@456')), 0),
(11, 'nirosha_officer', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Officer@789')), 0),
(14, 'roshan_officer', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Officer@321')), 0),

-- Environmental Group Users
(8, 'sachintha_env', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Env@123')), 0),
(9, 'priyanka_env', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Env@456')), 0),
(15, 'sanduni_env', HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), 'Env@789')), 0);
GO



-- Insert records into Environmental_Data
INSERT INTO Environmental_Data(Sensor_ID, Pollutant_Value, Recorded_Time)
 VALUES
 (1, 40.5, '2025-09-01 08:00'),
(12, 45.2, '2025-09-02 08:00'),
(9, 3.5, '2025-09-01 09:00'),
(11, 4.2, '2025-09-03 09:00'),
(2, 34.0, '2025-09-01 10:00'),
(3, 36.5, '2025-09-02 10:00'),
(8, 72.0, '2025-09-01 11:00'),
(6, 75.5, '2025-09-02 11:00'),
(5, 2.5, '2025-09-01 12:00'),
(4, 3.2, '2025-09-02 12:00'),
(7, 55.0, '2025-09-03 08:30'),
(13, 6.0, '2025-09-04 09:45'),
(15, 37.0, '2025-09-05 10:15'),
(14, 80.0, '2025-09-05 11:00'),
(10, 4.5, '2025-09-06 12:00');
GO

-- Insert records into Report
INSERT INTO Report(User_ID, Report_Title, [Description], [Date])
 VALUES
 (1, 'Air Quality Monthly Report', 'Admin compiled air quality data from Colombo Fort and Dehiwala sensors.', '2025-09-20'),
 (2, 'System Operations Log', 'Admin reviewed system activity and alerts from multiple sensors.', '2025-09-21'),
 (3, 'Waste Management Summary', 'Public servant monitoring garbage levels across Colombo district.', '2025-09-18'),
 (4, 'Water Pollution Summary', 'Public servant analyzed turbidity data from Negombo and Polonnaruwa.', '2025-09-19'),
 (5, 'Temperature Monitoring Report', 'Public servant tracked temperature variations in Kandy and Nuwara Eliya.', '2025-09-20'),
 (6, 'Noise Level Report', 'Public servant reviewed urban noise complaints in Galle and Dehiwala.', '2025-09-21'),
 (7, 'Citizen Air Quality Report', 'Citizen accessed PM2.5 updates from Colombo sensors.', '2025-09-22'),
 (8, 'Citizen Water Report', 'Citizen checked daily river turbidity data.', '2025-09-23'),
 (9, 'Citizen Waste Report', 'Citizen submitted feedback on garbage collection in Colombo.', '2025-09-24'),
 (10, 'Citizen Temperature Report', 'Citizen monitored daily temperature alerts in hill country.', '2025-09-24'),
 (11, 'Environmental Group AQI Report', 'Group analyzed PM2.5 levels across urban Colombo.', '2025-09-20'),
 (12, 'Environmental Group Water Report', 'Group published results of water quality monitoring in Negombo.', '2025-09-21'),
 (13, 'Environmental Group Noise Report', 'Group raised concerns about noise pollution in Dehiwala and Galle.', '2025-09-22'),
 (14, 'Environmental Group Temperature Report', 'Group issued high temperature alerts for citizens.', '2025-09-23'),
 (15, 'Environmental Group Waste Report', 'Group evaluated garbage disposal efficiency in city districts.', '2025-09-24');
 GO

-- Insert records into Action
INSERT INTO [Action](Event_ID, User_ID, Action_Name, Status, [Date])
 VALUES
 (1, 1, 'Send Air Quality Notification', 'Completed', '2025-09-01'),
 (2, 2, 'Check Chemical Spill', 'In Progress', '2025-09-02'),
 (3, 4, 'Investigate Water Contamination', 'Completed', '2025-09-03'),
 (4, 3, 'Temperature Monitoring', 'In Progress', '2025-09-04'),
 (5, 5, 'Waste Inspection', 'Completed', '2025-09-05'),
 (6, 6, 'Send PM2.5 Alert', 'Planned', '2025-09-06'),
 (7, 7, 'Monitor River Turbidity', 'Completed', '2025-09-07'),
 (8, 9, 'Temperature Sensor Maintenance', 'In Progress', '2025-09-08'),
 (9, 8, 'Check Temperature Calibration', 'Planned', '2025-09-09'),
 (10, 10, 'Garbage Collection Follow-up', 'Completed', '2025-09-10'),
 (11, 11, 'Air Quality Recheck', 'Completed', '2025-09-11'),
 (12, 12, 'Water Turbidity Analysis', 'In Progress', '2025-09-12'),
 (13, 14, 'Temperature Alert Response', 'Completed', '2025-09-13'),
 (14, 13, 'High Temperature Investigation', 'Planned', '2025-09-14'),
 (15, 15, 'Waste Management Action', 'Completed', '2025-09-15'),
 (16, 8, 'Check Temperature Levels in Colombo Fort', 'Completed', '2025-09-16'),
 (17, 3, 'Temperature Spike Investigation', 'In Progress', '2025-09-17'),
 (18, 12, 'Water Pollution Follow-up', 'Completed', '2025-09-18'),
 (19, 1, 'Air Quality Alert Verification', 'Planned', '2025-09-19'),
 (20, 10, 'Waste Disposal Review', 'In Progress', '2025-09-20'),
 (21, 11, 'AQI Monthly Analysis', 'Completed', '2025-09-21'),
 (22, 7, 'River Pollution Check', 'Completed', '2025-09-22');
 GO

-- Insert records into Sensor_Maintenance
INSERT INTO Sensor_Maintenance(Sensor_ID, User_ID, [Status], [Description], [Date])
 VALUES
 (1, 2, 'Completed', 'AQ Sensor Colombo Fort calibration', '2025-09-01'),
 (2, 4, 'Completed', 'Water Sensor Dehiwala maintenance', '2025-09-02'),
 (3, 5, 'In Progress', 'Temp Sensor Galle Face Green battery replacement', '2025-09-03'),
 (4, 6, 'Scheduled', 'Waste Sensor Bambalapitiya inspection', '2025-09-04'),
 (5, 3, 'Completed', 'Waste Sensor Wellawatte check', '2025-09-05'),
 (6, 2, 'Completed', 'AQ Sensor Mount Lavinia calibration', '2025-09-06'),
 (7, 4, 'Scheduled', 'Water Sensor Kollupitiya maintenance', '2025-09-07'),
 (8, 5, 'In Progress', 'Temp Sensor Kotahena calibration', '2025-09-08'),
 (9, 6, 'Completed', 'AQ Sensor Borella calibration', '2025-09-09'),
 (10, 3, 'Completed', 'Waste Sensor Pettah inspection', '2025-09-10'),
 (11, 1, 'Completed', 'AQ Sensor Narahenpita calibration', '2025-09-11'),
 (12, 2, 'Completed', 'Water Sensor Cinnamon Gardens maintenance', '2025-09-12'),
 (13, 5, 'In Progress', 'Temp Sensor Rajagiriya calibration', '2025-09-13'),
 (14, 6, 'Completed', 'AQ Sensor Thimbirigasyaya check', '2025-09-14'),
 (15, 3, 'Scheduled', 'Waste Sensor Dematagoda maintenance', '2025-09-15');
 GO

-- Insert records into Alert
INSERT INTO Alert(User_ID, Threshold_ID, [Message], [Description])
 VALUES
 (1, 1, 'PM2.5 High', 'PM2.5 crossed warning level in Colombo Fort'),
 (5, 2, 'PM2.5 Critical', 'PM2.5 reached critical level in Dehiwala'),
 (3, 3, 'Water Turbidity Warning', 'Turbidity crossed warning level in Galle Face Green'),
 (6, 4, 'Water Turbidity Critical', 'Water pollution reached critical level in Bambalapitiya'),
 (2, 5, 'Temperature Warning', 'Temperature exceeded warning in Wellawatte'),
 (4, 6, 'Temperature Critical', 'Temperature reached critical level in Mount Lavinia'),
 (7, 7, 'Waste Warning', 'Waste Score exceeded threshold in Kollupitiya'),
 (8, 8, 'Waste Critical', 'Waste Score reached critical level in Kotahena'),
 (9, 9, 'PM2.5 Normal', 'Air quality returned to normal in Borella'),
 (10, 10, 'Water Turbidity Normal', 'Water quality restored to normal in Pettah'),
 (11, 11, 'Temperature Normal', 'Temperature back to normal range in Narahenpita'),
 (12, 12, 'Waste Normal', 'Waste levels normalized in Cinnamon Gardens'),
 (13, 1, 'PM2.5 High', 'PM2.5 crossed warning level in Rajagiriya'),
 (14, 3, 'Water Turbidity Critical', 'Water pollution reached critical level in Thimbirigasyaya'),
 (15, 5, 'Temperature Warning', 'Temperature exceeded warning in Dematagoda');
 GO

-- =============================================
-- User Access Control: Admin, Operator, Citizen
-- =============================================


USE GreenTrack;
GO


-- 1. Create SQL Server logins for Admins, Citizens, Public Servants, Environmental Group
-- Admin Users
CREATE LOGIN malsha_admin WITH PASSWORD = 'Admin@123';
CREATE LOGIN dinesh_admin WITH PASSWORD = 'Admin@456';
GO

-- Citizen Users
CREATE LOGIN supun_citizen WITH PASSWORD = 'Citizen@123';
CREATE LOGIN nadeesha_citizen WITH PASSWORD = 'Citizen@456';
CREATE LOGIN chamara_citizen WITH PASSWORD = 'Citizen@789';
CREATE LOGIN tharindu_citizen WITH PASSWORD = 'Citizen@321';
CREATE LOGIN dulani_citizen WITH PASSWORD = 'Citizen@654';
CREATE LOGIN chamara2_citizen WITH PASSWORD = 'Citizen@987';
GO

-- Public Servant Users
CREATE LOGIN ravindra_officer WITH PASSWORD = 'Officer@123';
CREATE LOGIN anushka_officer WITH PASSWORD = 'Officer@456';
CREATE LOGIN nirosha_officer WITH PASSWORD = 'Officer@789';
CREATE LOGIN roshan_officer WITH PASSWORD = 'Officer@321';
GO

-- Environmental Group Users
CREATE LOGIN sachintha_env WITH PASSWORD = 'Env@123';
CREATE LOGIN priyanka_env WITH PASSWORD = 'Env@456';
CREATE LOGIN sanduni_env WITH PASSWORD = 'Env@789';
GO


-- 2. Create database users linked to logins
-- Admin Users
CREATE USER [malsha_admin] FOR LOGIN [malsha_admin];
CREATE USER [dinesh_admin] FOR LOGIN [dinesh_admin];

-- Citizen Users
CREATE USER [supun_citizen] FOR LOGIN [supun_citizen];
CREATE USER [nadeesha_citizen] FOR LOGIN [nadeesha_citizen];
CREATE USER [chamara_citizen] FOR LOGIN [chamara_citizen];
CREATE USER [tharindu_citizen] FOR LOGIN [tharindu_citizen];
CREATE USER [dulani_citizen] FOR LOGIN [dulani_citizen];
CREATE USER [chamara2_citizen] FOR LOGIN [chamara2_citizen];

-- Public Servant Users
CREATE USER [ravindra_officer] FOR LOGIN [ravindra_officer];
CREATE USER [anushka_officer] FOR LOGIN [anushka_officer];
CREATE USER [nirosha_officer] FOR LOGIN [nirosha_officer];
CREATE USER [roshan_officer] FOR LOGIN [roshan_officer];

-- Environmental Group Users
CREATE USER [sachintha_env] FOR LOGIN [sachintha_env];
CREATE USER [priyanka_env] FOR LOGIN [priyanka_env];
CREATE USER [sanduni_env] FOR LOGIN [sanduni_env];


-- 3. Assign roles and permissions
-- 1. Admin: full database control
ALTER ROLE db_owner ADD MEMBER [malsha_admin];
ALTER ROLE db_owner ADD MEMBER [dinesh_admin];

-- 2. Citizen:  Read-only access to Environmental_Event and Alert tables
-- User Roles: Assigning permissions via roles is better than individual grants
CREATE ROLE Citizen_Role;

GRANT SELECT ON Environmental_Event TO Citizen_Role;
GRANT SELECT ON Alert TO Citizen_Role;

ALTER ROLE Citizen_Role ADD MEMBER [supun_citizen];
ALTER ROLE Citizen_Role ADD MEMBER [nadeesha_citizen];
ALTER ROLE Citizen_Role ADD MEMBER [chamara_citizen];
ALTER ROLE Citizen_Role ADD MEMBER [tharindu_citizen];
ALTER ROLE Citizen_Role ADD MEMBER [dulani_citizen];
ALTER ROLE Citizen_Role ADD MEMBER [chamara2_citizen];
GO

-- 3. Public Servant Users
-- Read and update permissions for Environmental_Event, Alert, and Report tables
CREATE ROLE Public_Servant_Role;

GRANT SELECT, UPDATE ON Environmental_Event TO Public_Servant_Role;
GRANT SELECT, UPDATE ON Alert TO Public_Servant_Role;
GRANT SELECT, UPDATE ON Report TO Public_Servant_Role;

ALTER ROLE Public_Servant_Role ADD MEMBER [ravindra_officer];
ALTER ROLE Public_Servant_Role ADD MEMBER [anushka_officer];
ALTER ROLE Public_Servant_Role ADD MEMBER [nirosha_officer];
ALTER ROLE Public_Servant_Role ADD MEMBER [roshan_officer];
GO

-- 4. Environmental Group Users
-- Environmental_Group_Role: Can view Environmental_Data, Alert, Report, and fully manage Environmental_Event.
CREATE ROLE Environmental_Group_Role;

GRANT SELECT ON Environmental_Data TO Environmental_Group_Role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Environmental_Event TO Environmental_Group_Role;
GRANT SELECT ON Alert TO Environmental_Group_Role;
GRANT SELECT ON Report TO Environmental_Group_Role;

ALTER ROLE Environmental_Group_Role ADD MEMBER [sachintha_env];
ALTER ROLE Environmental_Group_Role ADD MEMBER [priyanka_env];
ALTER ROLE Environmental_Group_Role ADD MEMBER [sanduni_env];
GO


-- Remove permission to modify records in Environmental_Event from Public Servants
REVOKE UPDATE ON Environmental_Event FROM Public_Servant_Role;
GO

-- This procedure adds a new record to the Environmental_Event table.
-- It records the severity, detection time, location, and event type of the event.
-- After insertion, it prints a confirmation message.
CREATE PROCEDURE Add_Event
 @Severity VARCHAR(100),
 @Detected_Time DATETIME,
 @Location_ID INT,
 @Event_Type_ID INT
AS
BEGIN
 SET NOCOUNT ON;     -- Prevents SQL Server from showing "rows affected" messages after insert/update/delete.
 INSERT INTO Environmental_Event (Severity, Detected_Time, Location_ID, Event_Type_ID)
 VALUES (@Severity, @Detected_Time, @Location_ID, @Event_Type_ID);
 PRINT 'Environmental event added successfully!';
END;
GO


-- Execute the stored procedure 'Add_Event' to insert a new Environmental_Event
EXEC Add_Event 'High','2025-09-29 09:00', 1, 1;


-- Trigger: trg_UpdateSensorStatus
-- Purpose: Updates a sensor to 'Inactive' when a critical value is detected.
CREATE TRIGGER trg_UpdateSensorStatus
ON Environmental_Data
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Sensor
    SET Status = 'Inactive'
    FROM Sensor
    INNER JOIN inserted     -- 'inserted' is a special temporary table that holds the new rows added to Environmental_Data.
      ON Sensor.Sensor_ID = inserted.Sensor_ID   
    INNER JOIN Threshold
      ON Sensor.Sensor_Type_ID = Threshold.Sensor_Type_ID
    WHERE inserted.Pollutant_Value >= Threshold.Warning_Level
      AND Threshold.Status = 'Critical';
END;
GO


-- ============================================================
-- Query Section: Retrieve and Test Data
-- Description: This section contains queries to check inserted
--               records and display results
-- ============================================================

USE GreenTrack

-- 1. List of details of all sensors.
SELECT Sensor.Sensor_ID,
       Sensor.Sensor_Name,
       Sensor_Type.Sensor_Type_Name,
       Location.Location_Name,
       Sensor.Status,
       Sensor.Pollutant_Monitored,
       Sensor.Installation_Date
FROM Sensor
LEFT JOIN Sensor_Type
     ON Sensor.Sensor_Type_ID = Sensor_Type.Sensor_Type_ID
LEFT JOIN Location
     ON Sensor.Location_ID = Location.Location_ID
ORDER BY Sensor_ID;


-- 2. List of environmental data of a specific sensor.
SELECT Sensor.Sensor_ID,
       Sensor.Sensor_Name,
       Sensor.Pollutant_Monitored,
       Environmental_Data.Pollutant_Value,
       Environmental_Data.Recorded_Time,
       Location.Location_Name,
       Sensor.Status
FROM Environmental_Data
LEFT JOIN Sensor
      ON Environmental_Data.Sensor_ID = Sensor.Sensor_ID
LEFT JOIN Location
      ON Sensor.Location_ID = Location.Location_ID
WHERE Sensor.Sensor_ID = 3
ORDER BY Environmental_Data.Recorded_Time


-- 3. List of events details at a specific location. 
-- Using LEFT JOIN to ensure all events are included in the report, even if some location or event type details are missing,
-- which can happen in real-world data entry scenarios.
-- Showing names instead of IDs so the report is easier to read and understand
SELECT Location.Location_Name,
       Event_Type.Event_Type_Name,
       Environmental_Event.Severity,
       Environmental_Event.Detected_Time
FROM Environmental_Event
LEFT JOIN Location
       ON Environmental_Event.Location_ID = Location.Location_ID
LEFT JOIN Event_Type
       ON Environmental_Event.Event_Type_ID = Event_Type.Event_Type_ID
WHERE Location.Location_ID = 1
ORDER BY Environmental_Event.Detected_Time;


-- 4. List of average pollution level at each location. 
-- Using RIGHT JOIN to keep all Locations in the result, even if no pollution data exists yet
-- Shows query execution timestamp for reporting purposes
SELECT Location.Location_Name,
       Sensor.Pollutant_Monitored,  
       COALESCE(AVG(Environmental_Data.Pollutant_Value),0) AS Average_Pollution_Level,  -- Replace NULL averages with 0 so locations with no data show a meaningful value
       GETDATE() AS Monitored_Date    -- Adding current date to show when the average pollution was calculated
FROM Environmental_Data
RIGHT JOIN Sensor
      ON Environmental_Data.Sensor_ID = Sensor.Sensor_ID
RIGHT JOIN Location
      ON Sensor.Location_ID = Location.Location_ID
GROUP BY Location.Location_Name,
         Sensor.Pollutant_Monitored
ORDER BY Average_Pollution_Level DESC;


-- 5. List of all locations that have experienced more than 5 environmental events in the last 30 days.
SELECT Location.Location_ID,
       Location.Location_Name,
       Location.City_District,
       Event_Type.Event_Type_Name,
       COUNT(Event_Type.Event_Type_ID) AS Event_Count
FROM  Location
LEFT JOIN Environmental_Event
      ON Location.Location_ID = Environmental_Event.Location_ID
      AND Environmental_Event.Detected_Time >= DATEADD(DAY, -60,GETDATE())  -- Date range extended to 60 days because the original 30 days only included events from when the SQL was first created, so some locations did not meet the threshold for testing.
      AND Environmental_Event.Event_Type_ID IN (1,2)    -- Only include events of type Pollution Spike (1) or Hazardous Material Leak (2)
LEFT JOIN Event_Type
      ON Environmental_Event.Event_Type_ID =Event_Type.Event_Type_ID
GROUP BY Location.Location_ID,
         Location.Location_Name,
         Location.City_District,
         Event_Type.Event_Type_Name
HAVING COUNT(Event_Type.Event_Type_ID) > 5
ORDER BY Event_Count DESC;


