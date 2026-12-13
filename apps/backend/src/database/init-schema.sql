IF DB_ID(N'AssurAuto') IS NULL
BEGIN
    CREATE DATABASE AssurAuto;
END;
GO

USE AssurAuto;
GO

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users (
        UserId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Users PRIMARY KEY,
        FullName NVARCHAR(120) NOT NULL,
        Email NVARCHAR(320) NOT NULL,
        EmailNormalized NVARCHAR(320) NOT NULL,
        PasswordHash NVARCHAR(255) NOT NULL,
        Role NVARCHAR(20) NOT NULL,
        IsActive BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT UQ_Users_EmailNormalized UNIQUE (EmailNormalized),
        CONSTRAINT CK_Users_FullName CHECK (LEN(LTRIM(RTRIM(FullName))) > 0),
        CONSTRAINT CK_Users_Role CHECK (Role IN (N'INSURED', N'MANAGER'))
    );
END;
GO

IF OBJECT_ID(N'dbo.Vehicles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Vehicles (
        VehicleId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Vehicles PRIMARY KEY,
        OwnerUserId BIGINT NOT NULL,
        RegistrationNumber NVARCHAR(20) NOT NULL,
        Make NVARCHAR(80) NOT NULL,
        Model NVARCHAR(80) NOT NULL,
        ModelYear SMALLINT NULL,
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Vehicles_CreatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_Vehicles_Users FOREIGN KEY (OwnerUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT UQ_Vehicles_Owner_Registration UNIQUE (OwnerUserId, RegistrationNumber),
        CONSTRAINT CK_Vehicles_ModelYear CHECK (ModelYear IS NULL OR ModelYear BETWEEN 1886 AND 2200)
    );
END;
GO

IF OBJECT_ID(N'dbo.InsuranceContracts', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.InsuranceContracts (
        ContractId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_InsuranceContracts PRIMARY KEY,
        ContractNumber NVARCHAR(50) NOT NULL,
        InsuredUserId BIGINT NOT NULL,
        VehicleId BIGINT NOT NULL,
        CoverageType NVARCHAR(50) NOT NULL,
        StartDate DATE NOT NULL,
        EndDate DATE NULL,
        DeductibleAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_InsuranceContracts_Deductible DEFAULT (0),
        Status NVARCHAR(20) NOT NULL CONSTRAINT DF_InsuranceContracts_Status DEFAULT (N'ACTIVE'),
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_InsuranceContracts_CreatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT UQ_InsuranceContracts_ContractNumber UNIQUE (ContractNumber),
        CONSTRAINT UQ_InsuranceContracts_ContractVehicleInsured UNIQUE (ContractId, VehicleId, InsuredUserId),
        CONSTRAINT FK_InsuranceContracts_Users FOREIGN KEY (InsuredUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT FK_InsuranceContracts_Vehicles FOREIGN KEY (VehicleId) REFERENCES dbo.Vehicles(VehicleId),
        CONSTRAINT CK_InsuranceContracts_Dates CHECK (EndDate IS NULL OR EndDate >= StartDate),
        CONSTRAINT CK_InsuranceContracts_Deductible CHECK (DeductibleAmount >= 0),
        CONSTRAINT CK_InsuranceContracts_Status CHECK (Status IN (N'ACTIVE', N'SUSPENDED', N'EXPIRED', N'CANCELLED'))
    );
END;
GO

IF OBJECT_ID(N'dbo.Claims', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Claims (
        ClaimId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Claims PRIMARY KEY,
        ClaimReference NVARCHAR(30) NOT NULL,
        InsuredUserId BIGINT NOT NULL,
        VehicleId BIGINT NOT NULL,
        ContractId BIGINT NULL,
        IncidentAt DATETIME2(0) NOT NULL,
        IncidentLocation NVARCHAR(300) NULL,
        Description NVARCHAR(2000) NOT NULL,
        Status NVARCHAR(20) NOT NULL CONSTRAINT DF_Claims_Status DEFAULT (N'INCOMPLET'),
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Claims_CreatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Claims_UpdatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT UQ_Claims_ClaimReference UNIQUE (ClaimReference),
        CONSTRAINT FK_Claims_Users FOREIGN KEY (InsuredUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT FK_Claims_Vehicles FOREIGN KEY (VehicleId) REFERENCES dbo.Vehicles(VehicleId),
        CONSTRAINT FK_Claims_Contract FOREIGN KEY (ContractId, VehicleId, InsuredUserId)
            REFERENCES dbo.InsuranceContracts(ContractId, VehicleId, InsuredUserId),
        CONSTRAINT CK_Claims_Status CHECK (Status IN (
            N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE'
        ))
    );
END;
GO

IF OBJECT_ID(N'dbo.ClaimEvents', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClaimEvents (
        ClaimEventId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ClaimEvents PRIMARY KEY,
        ClaimId BIGINT NOT NULL,
        ActorUserId BIGINT NULL,
        EventType NVARCHAR(50) NOT NULL,
        PreviousStatus NVARCHAR(20) NULL,
        NewStatus NVARCHAR(20) NULL,
        Comment NVARCHAR(1000) NULL,
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_ClaimEvents_CreatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_ClaimEvents_Claims FOREIGN KEY (ClaimId) REFERENCES dbo.Claims(ClaimId),
        CONSTRAINT FK_ClaimEvents_Actor FOREIGN KEY (ActorUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT CK_ClaimEvents_Status CHECK (
            (PreviousStatus IS NULL OR PreviousStatus IN (N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE'))
            AND
            (NewStatus IS NULL OR NewStatus IN (N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE'))
        )
    );
END;
GO

IF OBJECT_ID(N'dbo.ClaimRequests', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClaimRequests (
        ClaimRequestId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ClaimRequests PRIMARY KEY,
        ClaimId BIGINT NOT NULL,
        RequestedByUserId BIGINT NOT NULL,
        RequestText NVARCHAR(1000) NOT NULL,
        Status NVARCHAR(20) NOT NULL CONSTRAINT DF_ClaimRequests_Status DEFAULT (N'OPEN'),
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_ClaimRequests_CreatedAt DEFAULT (SYSUTCDATETIME()),
        ResolvedAt DATETIME2(0) NULL,
        CONSTRAINT FK_ClaimRequests_Claims FOREIGN KEY (ClaimId) REFERENCES dbo.Claims(ClaimId),
        CONSTRAINT FK_ClaimRequests_Users FOREIGN KEY (RequestedByUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT CK_ClaimRequests_Status CHECK (Status IN (N'OPEN', N'RESPONDED', N'CANCELLED'))
    );
END;
GO

IF OBJECT_ID(N'dbo.ClaimRequestItems', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClaimRequestItems (
        ClaimRequestItemId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ClaimRequestItems PRIMARY KEY,
        ClaimRequestId BIGINT NOT NULL,
        ItemDescription NVARCHAR(300) NOT NULL,
        IsFulfilled BIT NOT NULL CONSTRAINT DF_ClaimRequestItems_IsFulfilled DEFAULT (0),
        FulfilledAt DATETIME2(0) NULL,
        CONSTRAINT FK_ClaimRequestItems_ClaimRequests FOREIGN KEY (ClaimRequestId)
            REFERENCES dbo.ClaimRequests(ClaimRequestId)
    );
END;
GO

IF OBJECT_ID(N'dbo.ClaimResponses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClaimResponses (
        ClaimResponseId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ClaimResponses PRIMARY KEY,
        ClaimId BIGINT NOT NULL,
        QuestionCode NVARCHAR(80) NOT NULL,
        QuestionText NVARCHAR(500) NOT NULL,
        AnswerValue NVARCHAR(2000) NOT NULL,
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_ClaimResponses_CreatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_ClaimResponses_UpdatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT FK_ClaimResponses_Claims FOREIGN KEY (ClaimId) REFERENCES dbo.Claims(ClaimId),
        CONSTRAINT UQ_ClaimResponses_Claim_Question UNIQUE (ClaimId, QuestionCode)
    );
END;
GO

IF OBJECT_ID(N'dbo.Documents', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Documents (
        DocumentId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Documents PRIMARY KEY,
        ClaimId BIGINT NOT NULL,
        UploadedByUserId BIGINT NOT NULL,
        DocumentType NVARCHAR(50) NOT NULL,
        OriginalFileName NVARCHAR(255) NOT NULL,
        StorageKey NVARCHAR(500) NOT NULL,
        MimeType NVARCHAR(100) NOT NULL,
        SizeBytes BIGINT NOT NULL,
        VerificationStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Documents_VerificationStatus DEFAULT (N'PENDING'),
        UploadedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Documents_UploadedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT UQ_Documents_StorageKey UNIQUE (StorageKey),
        CONSTRAINT FK_Documents_Claims FOREIGN KEY (ClaimId) REFERENCES dbo.Claims(ClaimId),
        CONSTRAINT FK_Documents_UploadedBy FOREIGN KEY (UploadedByUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT CK_Documents_SizeBytes CHECK (SizeBytes > 0),
        CONSTRAINT CK_Documents_DocumentType CHECK (
            DocumentType IN (N'PHOTO', N'CONSTAT_AMIABLE', N'AUTRE_JUSTIFICATIF')
        ),
        CONSTRAINT CK_Documents_VerificationStatus CHECK (VerificationStatus IN (N'PENDING', N'ACCEPTED', N'REJECTED'))
    );
END;
GO

IF OBJECT_ID(N'dbo.Notifications', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Notifications (
        NotificationId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Notifications PRIMARY KEY,
        UserId BIGINT NOT NULL,
        ClaimId BIGINT NULL,
        NotificationType NVARCHAR(50) NOT NULL,
        Title NVARCHAR(160) NOT NULL,
        Message NVARCHAR(1000) NOT NULL,
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Notifications_CreatedAt DEFAULT (SYSUTCDATETIME()),
        ReadAt DATETIME2(0) NULL,
        CONSTRAINT FK_Notifications_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT FK_Notifications_Claims FOREIGN KEY (ClaimId) REFERENCES dbo.Claims(ClaimId)
    );
END;
GO

IF COL_LENGTH(N'dbo.Users', N'FullName') IS NULL
    ALTER TABLE dbo.Users ADD FullName NVARCHAR(120) NULL;
GO

IF EXISTS (SELECT 1 FROM dbo.Users WHERE FullName IS NULL OR LEN(LTRIM(RTRIM(FullName))) = 0)
    THROW 51004, 'Renseignez le nom des utilisateurs existants avant de rendre FullName obligatoire.', 1;
GO

IF EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.Users') AND name = N'FullName' AND is_nullable = 1
)
    ALTER TABLE dbo.Users ALTER COLUMN FullName NVARCHAR(120) NOT NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Users_FullName' AND parent_object_id = OBJECT_ID(N'dbo.Users'))
    ALTER TABLE dbo.Users ADD CONSTRAINT CK_Users_FullName CHECK (LEN(LTRIM(RTRIM(FullName))) > 0);
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.Claims')
      AND name = N'ContractId'
      AND is_nullable = 0
)
BEGIN
    IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Claims_Contract' AND parent_object_id = OBJECT_ID(N'dbo.Claims'))
        ALTER TABLE dbo.Claims DROP CONSTRAINT FK_Claims_Contract;

    ALTER TABLE dbo.Claims ALTER COLUMN ContractId BIGINT NULL;
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Claims_Contract' AND parent_object_id = OBJECT_ID(N'dbo.Claims'))
    ALTER TABLE dbo.Claims ADD CONSTRAINT FK_Claims_Contract
        FOREIGN KEY (ContractId, VehicleId, InsuredUserId)
        REFERENCES dbo.InsuranceContracts(ContractId, VehicleId, InsuredUserId);
GO

IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Claims_CompletenessStatus' AND parent_object_id = OBJECT_ID(N'dbo.Claims'))
    ALTER TABLE dbo.Claims DROP CONSTRAINT CK_Claims_CompletenessStatus;
GO

IF OBJECT_ID(N'dbo.DF_Claims_CompletenessStatus', N'D') IS NOT NULL
    ALTER TABLE dbo.Claims DROP CONSTRAINT DF_Claims_CompletenessStatus;
GO

IF COL_LENGTH(N'dbo.Claims', N'CompletenessStatus') IS NOT NULL
   AND EXISTS (SELECT 1 FROM dbo.Claims)
    THROW 51003, 'La table Claims contient des données avec l''ancien statut de complétude; vérifiez et migrez ces données avant de supprimer la colonne.', 1;
GO

IF COL_LENGTH(N'dbo.Claims', N'CompletenessStatus') IS NOT NULL
    ALTER TABLE dbo.Claims DROP COLUMN CompletenessStatus;
GO

IF EXISTS (
    SELECT 1 FROM dbo.Claims
    WHERE Status NOT IN (
        N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE',
        N'DRAFT', N'SUBMITTED', N'UNDER_REVIEW', N'NEEDS_INFO',
        N'IN_PROGRESS', N'SETTLED', N'CLOSED'
    )
)
    THROW 51000, 'Un statut de dossier ne peut pas être converti selon le diagramme UML.', 1;
GO

IF EXISTS (
    SELECT 1 FROM dbo.ClaimEvents
    WHERE (PreviousStatus IS NOT NULL AND PreviousStatus NOT IN (
        N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE',
        N'DRAFT', N'SUBMITTED', N'UNDER_REVIEW', N'NEEDS_INFO',
        N'IN_PROGRESS', N'SETTLED', N'CLOSED'
    ))
       OR (NewStatus IS NOT NULL AND NewStatus NOT IN (
        N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE',
        N'DRAFT', N'SUBMITTED', N'UNDER_REVIEW', N'NEEDS_INFO',
        N'IN_PROGRESS', N'SETTLED', N'CLOSED'
    ))
)
    THROW 51001, 'Un statut d''événement ne peut pas être converti selon le diagramme UML.', 1;
GO

IF OBJECT_ID(N'dbo.CK_Claims_Status', N'C') IS NOT NULL
    ALTER TABLE dbo.Claims DROP CONSTRAINT CK_Claims_Status;
GO

IF OBJECT_ID(N'dbo.CK_ClaimEvents_Status', N'C') IS NOT NULL
    ALTER TABLE dbo.ClaimEvents DROP CONSTRAINT CK_ClaimEvents_Status;
GO

UPDATE dbo.Claims
SET Status = CASE Status
    WHEN N'DRAFT' THEN N'INCOMPLET'
    WHEN N'SUBMITTED' THEN N'SOUMIS'
    WHEN N'UNDER_REVIEW' THEN N'EN_EXAMEN'
    WHEN N'IN_PROGRESS' THEN N'EN_EXAMEN'
    WHEN N'NEEDS_INFO' THEN N'COMPLEMENT_DEMANDE'
    WHEN N'SETTLED' THEN N'VALIDE'
    WHEN N'CLOSED' THEN N'VALIDE'
    ELSE Status
END;

UPDATE dbo.ClaimEvents
SET PreviousStatus = CASE PreviousStatus
    WHEN N'DRAFT' THEN N'INCOMPLET'
    WHEN N'SUBMITTED' THEN N'SOUMIS'
    WHEN N'UNDER_REVIEW' THEN N'EN_EXAMEN'
    WHEN N'IN_PROGRESS' THEN N'EN_EXAMEN'
    WHEN N'NEEDS_INFO' THEN N'COMPLEMENT_DEMANDE'
    WHEN N'SETTLED' THEN N'VALIDE'
    WHEN N'CLOSED' THEN N'VALIDE'
    ELSE PreviousStatus
END,
    NewStatus = CASE NewStatus
    WHEN N'DRAFT' THEN N'INCOMPLET'
    WHEN N'SUBMITTED' THEN N'SOUMIS'
    WHEN N'UNDER_REVIEW' THEN N'EN_EXAMEN'
    WHEN N'IN_PROGRESS' THEN N'EN_EXAMEN'
    WHEN N'NEEDS_INFO' THEN N'COMPLEMENT_DEMANDE'
    WHEN N'SETTLED' THEN N'VALIDE'
    WHEN N'CLOSED' THEN N'VALIDE'
    ELSE NewStatus
END;
GO

DECLARE @StatusDefaultConstraint sysname;
DECLARE @DropStatusDefaultSql nvarchar(4000);
SELECT @StatusDefaultConstraint = dc.name
FROM sys.default_constraints dc
JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Claims') AND c.name = N'Status';

IF @StatusDefaultConstraint IS NOT NULL
BEGIN
    SET @DropStatusDefaultSql = N'ALTER TABLE dbo.Claims DROP CONSTRAINT ' + QUOTENAME(@StatusDefaultConstraint);
    EXEC sp_executesql @DropStatusDefaultSql;
END;

ALTER TABLE dbo.Claims ADD CONSTRAINT DF_Claims_Status DEFAULT (N'INCOMPLET') FOR Status;
ALTER TABLE dbo.Claims ADD CONSTRAINT CK_Claims_Status CHECK (
    Status IN (N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE')
);
ALTER TABLE dbo.ClaimEvents ADD CONSTRAINT CK_ClaimEvents_Status CHECK (
    (PreviousStatus IS NULL OR PreviousStatus IN (N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE'))
    AND
    (NewStatus IS NULL OR NewStatus IN (N'INCOMPLET', N'SOUMIS', N'EN_EXAMEN', N'COMPLEMENT_DEMANDE', N'VALIDE'))
);
GO

IF EXISTS (
    SELECT 1 FROM dbo.Documents
    WHERE DocumentType NOT IN (N'PHOTO', N'CONSTAT_AMIABLE', N'AUTRE_JUSTIFICATIF')
)
    THROW 51002, 'Un type de pièce existant n''est pas défini dans le diagramme UML.', 1;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Documents_DocumentType' AND parent_object_id = OBJECT_ID(N'dbo.Documents'))
    ALTER TABLE dbo.Documents ADD CONSTRAINT CK_Documents_DocumentType
        CHECK (DocumentType IN (N'PHOTO', N'CONSTAT_AMIABLE', N'AUTRE_JUSTIFICATIF'));
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Claims_Insured_Status' AND object_id = OBJECT_ID(N'dbo.Claims'))
    CREATE INDEX IX_Claims_Insured_Status ON dbo.Claims(InsuredUserId, Status);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Claims_Status_CreatedAt' AND object_id = OBJECT_ID(N'dbo.Claims'))
    CREATE INDEX IX_Claims_Status_CreatedAt ON dbo.Claims(Status, CreatedAt);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ClaimEvents_Claim_CreatedAt' AND object_id = OBJECT_ID(N'dbo.ClaimEvents'))
    CREATE INDEX IX_ClaimEvents_Claim_CreatedAt ON dbo.ClaimEvents(ClaimId, CreatedAt);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ClaimRequests_Claim_Status' AND object_id = OBJECT_ID(N'dbo.ClaimRequests'))
    CREATE INDEX IX_ClaimRequests_Claim_Status ON dbo.ClaimRequests(ClaimId, Status);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ClaimRequestItems_Request' AND object_id = OBJECT_ID(N'dbo.ClaimRequestItems'))
    CREATE INDEX IX_ClaimRequestItems_Request ON dbo.ClaimRequestItems(ClaimRequestId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Documents_Claim' AND object_id = OBJECT_ID(N'dbo.Documents'))
    CREATE INDEX IX_Documents_Claim ON dbo.Documents(ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Notifications_User_CreatedAt' AND object_id = OBJECT_ID(N'dbo.Notifications'))
    CREATE INDEX IX_Notifications_User_CreatedAt ON dbo.Notifications(UserId, CreatedAt DESC);
GO
