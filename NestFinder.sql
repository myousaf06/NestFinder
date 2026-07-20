USE master;
GO

IF EXISTS (SELECT * FROM sys.databases WHERE name = 'NestFinderDb')
BEGIN
    ALTER DATABASE NestFinderDb SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE NestFinderDb;
END
GO

CREATE DATABASE NestFinderDb;
GO
USE NestFinderDb;
GO

-- 1. Users
CREATE TABLE Users (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    FullName VARCHAR(100) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    Phone VARCHAR(20) NOT NULL,
    Username VARCHAR(50) NOT NULL UNIQUE,
    PasswordHash VARCHAR(64) NOT NULL,
    Role VARCHAR(20) NOT NULL CHECK (Role IN ('Admin', 'Customer')),
    IsActive BIT NOT NULL DEFAULT 1,
    CreatedAt DATETIME NOT NULL DEFAULT GETDATE()
);

-- 2. Properties
CREATE TABLE Properties (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Title VARCHAR(150) NOT NULL,
    City VARCHAR(100) NOT NULL DEFAULT '',
    Type VARCHAR(50) NOT NULL CHECK (Type IN ('Residential', 'Commercial')),
    Price DECIMAL(18,2) NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Available' CHECK (Status IN ('Available', 'Sold', 'Rented', 'Deleted')),
    Bedrooms INT NOT NULL DEFAULT 0,
    Bathrooms INT NOT NULL DEFAULT 0,
    AreaSqFt INT NOT NULL DEFAULT 0,
    Description TEXT NULL,
    UserId INT NULL FOREIGN KEY REFERENCES Users(Id),
    CreatedAt DATETIME NOT NULL DEFAULT GETDATE()
);

-- 3. Transactions
CREATE TABLE Transactions (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PropertyId INT NOT NULL FOREIGN KEY REFERENCES Properties(Id),
    CustomerId INT NOT NULL FOREIGN KEY REFERENCES Users(Id),
    Type VARCHAR(10) NOT NULL CHECK (Type IN ('Buy', 'Rent')),
    Amount DECIMAL(18,2) NOT NULL,
    PaymentMethod VARCHAR(30) NULL DEFAULT 'Cash',
    Notes TEXT NULL,
    Date DATETIME NOT NULL DEFAULT GETDATE(),
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK (Status IN ('Pending', 'Completed', 'Cancelled')),
    PaymentStatus VARCHAR(20) NOT NULL DEFAULT 'Unpaid'
);

-- 4. PropertyImages
CREATE TABLE PropertyImages (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PropertyId INT NOT NULL FOREIGN KEY REFERENCES Properties(Id) ON DELETE CASCADE,
    ImagePath VARCHAR(500) NOT NULL
);

-- 5. Favorites
CREATE TABLE Favorites (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NOT NULL FOREIGN KEY REFERENCES Users(Id) ON DELETE CASCADE,
    PropertyId INT NOT NULL FOREIGN KEY REFERENCES Properties(Id) ON DELETE CASCADE,
    CreatedAt DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UQ_Favorites UNIQUE (UserId, PropertyId)
);

-- 6. Reviews
CREATE TABLE Reviews (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PropertyId INT NOT NULL FOREIGN KEY REFERENCES Properties(Id) ON DELETE CASCADE,
    UserId INT NOT NULL FOREIGN KEY REFERENCES Users(Id),
    Rating INT NOT NULL CHECK (Rating BETWEEN 1 AND 5),
    Comment TEXT NULL,
    CreatedAt DATETIME NOT NULL DEFAULT GETDATE()
);

-- 7. Viewings
CREATE TABLE Viewings (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PropertyId INT NOT NULL FOREIGN KEY REFERENCES Properties(Id) ON DELETE CASCADE,
    CustomerId INT NOT NULL FOREIGN KEY REFERENCES Users(Id),
    ViewingTime DATETIME NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Scheduled' CHECK (Status IN ('Scheduled', 'Completed', 'Cancelled'))
);
GO

-- SEED DATA
-- admin123 -> 240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9
-- password123 -> ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f

INSERT INTO Users (FullName, Email, Phone, Username, PasswordHash, Role) VALUES
('System Admin',   'admin@nestfinder.com',   '+92-300-1234567', 'admin',    '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9', 'Admin'),
('Muhammad Ali',   'muhammad.ali@example.com',   '+92-321-9876543', 'customer', 'ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f', 'Customer'),
('Ayesha Khan',    'ayesha.khan@example.com', '+92-333-5556667', 'ayesha_khan', 'ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f', 'Customer');

INSERT INTO Properties (Title, City, Type, Price, Status, Bedrooms, Bathrooms, AreaSqFt, Description, UserId) VALUES
('Luxury Beachfront Villa',       'Karachi',    'Residential', 12500000.00, 'Available', 5, 4, 4500, 'Stunning ocean-view villa with private beach access, modern interiors, and lush gardens.', 1),
('Modern City Loft Apartment',    'Lahore',     'Residential', 2800000.00,  'Available', 2, 1, 1200, 'Sleek urban loft in the heart of the city with rooftop terrace and smart home features.', 1),
('Premium Downtown Office Center','Islamabad',  'Commercial',  7500000.00,  'Available', 0, 2, 3200, 'Grade-A office space in prime business district with conference facilities and parking.', 1),
('Spacious Suburban Family Home', 'Rawalpindi', 'Residential', 4200000.00,  'Available', 4, 3, 2800, 'Family-friendly home with large backyard, modern kitchen, and quiet neighborhood.', 1),
('Busy Corner Retail Shop',       'Faisalabad', 'Commercial',  6500000.00,  'Available', 0, 1, 800,  'Prime retail location on busy intersection with high foot traffic and ample frontage.', 1),
('Vintage Victorian Townhouse',   'Multan',     'Residential', 8900000.00,  'Sold',      3, 2, 2200, 'Charming period property with original features, updated amenities, and courtyard.', 1);

INSERT INTO Transactions (PropertyId, CustomerId, Type, Amount, PaymentMethod, Status) VALUES
(6, 2, 'Buy',  8900000.00, 'Bank Transfer', 'Completed'),
(2, 3, 'Rent', 45000.00,   'Cash',          'Pending');

INSERT INTO Viewings (PropertyId, CustomerId, ViewingTime, Status) VALUES
(1, 2, DATEADD(hour, 48, GETDATE()),  'Scheduled'),
(3, 3, DATEADD(hour, 72, GETDATE()),  'Scheduled'),
(4, 2, DATEADD(hour, 96, GETDATE()),  'Scheduled');

INSERT INTO Reviews (PropertyId, UserId, Rating, Comment) VALUES
(6, 2, 5, 'Absolutely beautiful property! The Victorian architecture is stunning and the modern updates are tasteful.'),
(1, 3, 4, 'Great location and amazing views. Would love to see more photos of the interior.');
GO

-- Dashboard Stats Stored Procedure
CREATE PROCEDURE sp_GetDashboardStats
AS
BEGIN
    SET NOCOUNT ON;

    -- Result 1: Counts
    SELECT 
        (SELECT COUNT(*) FROM Properties WHERE Status != 'Deleted') AS TotalProperties,
        (SELECT COUNT(*) FROM Properties WHERE Status = 'Available') AS Available,
        (SELECT COUNT(*) FROM Properties WHERE Status IN ('Sold', 'Rented')) AS SoldRented;

    -- Result 2: Top 5 Recent Transactions
    SELECT TOP 5 
        t.Id, p.Title AS PropertyTitle, t.Amount, u.FullName AS CustomerName, t.Date, t.Status
    FROM Transactions t
    JOIN Properties p ON t.PropertyId = p.Id
    JOIN Users u ON t.CustomerId = u.Id
    ORDER BY t.Date DESC;

    -- Result 3: Top 3 Upcoming Viewings
    SELECT TOP 3 
        v.Id, p.Title AS PropertyTitle, u.FullName AS CustomerName, v.ViewingTime, v.Status
    FROM Viewings v
    JOIN Properties p ON v.PropertyId = p.Id
    JOIN Users u ON v.CustomerId = u.Id
    WHERE v.ViewingTime >= GETDATE() AND v.Status = 'Scheduled'
    ORDER BY v.ViewingTime ASC;
END;
GO

PRINT 'NestFinderDb initialized successfully with all tables, seed data, and stored procedures.';
GO
