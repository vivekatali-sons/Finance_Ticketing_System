-- ============================================================================
-- Change a ticket's category via the FULL taxonomy node (Section → MainCat →
-- SubCat → Item), mirroring how tickets are created. Sets FinanceTaxonomyId +
-- SectionId, clears the legacy CATEGORYID/SUBCATEGORYID/ItemId so the detail shows
-- the new taxonomy names (COALESCE(cat.CATEGORYNAME, ft.MainCatName)), recomputes
-- the due date from the node's SLA, and logs Category + Due Date history.
-- Idempotent (CREATE OR ALTER).
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ChangeTaxonomy
    @WorkOrderId       BIGINT,
    @FinanceTaxonomyId BIGINT,
    @ModifiedBy        BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();

    DECLARE @OldFinTax BIGINT, @OldCatId BIGINT, @OldDue DATETIME;
    SELECT @OldFinTax = FinanceTaxonomyId, @OldCatId = CATEGORYID, @OldDue = DUEBYTIME
    FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    DECLARE @NewSec INT, @TaxSlaDays INT, @NewPath NVARCHAR(400);
    SELECT @NewSec = SectionId, @TaxSlaDays = SlaDays,
           @NewPath = MainCatName + N' / ' + SubCatName + N' / ' + ItemName
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;
    IF @NewSec IS NULL THROW 50050, 'Invalid taxonomy node.', 1;

    -- Recompute the due date from the node's SLA (same path as ticket create).
    DECLARE @NewDue DATETIME = NULL;
    IF @TaxSlaDays IS NOT NULL AND @TaxSlaDays > 0
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxSlaDays, @StartDate = @Now, @DueDate = @NewDue OUTPUT;

    -- Old display label: legacy category name, else the prior taxonomy path.
    DECLARE @OldDisp NVARCHAR(400);
    SELECT @OldDisp = CATEGORYNAME FROM dbo.CategoryDefinition WHERE CATEGORYID = @OldCatId;
    IF @OldDisp IS NULL
        SELECT @OldDisp = MainCatName + N' / ' + SubCatName + N' / ' + ItemName
        FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @OldFinTax;

    UPDATE dbo.WorkOrder
       SET FinanceTaxonomyId = @FinanceTaxonomyId,
           SectionId         = @NewSec,
           CATEGORYID        = NULL,   -- detail falls back to ft.MainCatName
           SUBCATEGORYID     = NULL,   -- ... ft.SubCatName
           ItemId            = NULL,   -- ... ft.ItemName
           SLAID             = NULL,   -- taxonomy SLA is expressed via DUEBYTIME
           DUEBYTIME         = COALESCE(@NewDue, DUEBYTIME),
           MODIFIEDBY        = @ModifiedBy,
           MODIFIEDTIME      = @Now
     WHERE WORKORDERID = @WorkOrderId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'Category', ISNULL(@OldDisp, N'(none)'), @NewPath, @ModifiedBy, @Now);
    IF @NewDue IS NOT NULL
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Due Date', ISNULL(CONVERT(NVARCHAR, @OldDue, 120), '(none)'), CONVERT(NVARCHAR, @NewDue, 120), @ModifiedBy, @Now);

    SELECT @@ROWCOUNT AS RowsAffected;
END
GO
