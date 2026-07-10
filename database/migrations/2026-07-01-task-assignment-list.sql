/* =============================================================================
   2026-07-01  Task assignment list (read-only view + export)
   -----------------------------------------------------------------------------
   One row per active predefined task, joined to its taxonomy item, with the
   task's assignee POOL (Finance_PredefinedTaskAssignee) aggregated. Mirrors the
   ticket assignment matrix but at the predefined-task level.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaskAssignment_List AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.SectionId,
        s.Code            AS SectionCode,
        t.BusinessUnitId,
        bu.BUCode,
        bu.BusinessUnitName,
        t.MainCatName,
        t.SubCatName,
        t.ItemName,
        pt.PredefinedTaskId,
        pt.TaskName,
        pt.SeqNo,
        pt.IsMandatory,
        pt.RequiresApproval,
        pt.AutoCreate,
        pt.SlaText,
        pt.Priority,
        (SELECT STRING_AGG(a.AssigneeName, ' | ') WITHIN GROUP (ORDER BY a.SeqNo)
         FROM dbo.Finance_PredefinedTaskAssignee a
         WHERE a.PredefinedTaskId = pt.PredefinedTaskId AND a.IsActive = 1) AS Assignees,
        (SELECT COUNT(*) FROM dbo.Finance_PredefinedTaskAssignee a
         WHERE a.PredefinedTaskId = pt.PredefinedTaskId AND a.IsActive = 1) AS AssigneeCount
    FROM dbo.Finance_PredefinedTask pt
    JOIN dbo.Finance_Taxonomy t   ON t.TaxonomyId = pt.TaxonomyId
    JOIN dbo.Finance_Section s    ON s.SectionId = t.SectionId
    LEFT JOIN dbo.BusinessUnitDefinition bu ON bu.BusinessUnitId = t.BusinessUnitId
    WHERE pt.IsActive = 1 AND t.IsActive = 1
    ORDER BY t.SectionId, bu.BUCode, t.MainCatName, t.SubCatName, t.ItemName, pt.SeqNo;
END
GO
