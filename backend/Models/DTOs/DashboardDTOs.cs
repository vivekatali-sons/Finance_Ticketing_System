namespace TicketingSystem.API.Models.DTOs;

public class DashboardSummary
{
    public int TotalTickets { get; set; }
    public int OpenTickets { get; set; }
    public int AssignedTickets { get; set; }
    public int InProgressTickets { get; set; }
    public int OnHoldTickets { get; set; }
    public int ResolvedTickets { get; set; }
    public int ClosedTickets { get; set; }
    public int CancelledTickets { get; set; }
    public int UnassignedTickets { get; set; }
    public int OverdueTickets { get; set; }
    public int WithinSLATickets { get; set; }
    public int HighPriorityTickets { get; set; }
    public int CompliantClosedTickets { get; set; }
    public int BreachedClosedTickets { get; set; }
    public int CreatedToday { get; set; }
    public int ClosedToday { get; set; }
    public int AvgResolutionHours { get; set; }
    public int SlaBreachPercent { get; set; }
    public int UnassignedHighPriorityTickets { get; set; }
    public int UnassignedNewToday { get; set; }
    public int UnassignedThisWeek { get; set; }
    public int UnassignedOlderThan24h { get; set; }
}

public class PriorityBreakdown
{
    public string PriorityName { get; set; } = "";
    public int PriorityId { get; set; }
    public int TicketCount { get; set; }
}

public class CategoryBreakdown
{
    public string CategoryName { get; set; } = "";
    public int CategoryId { get; set; }
    public int TicketCount { get; set; }
}

public class TechnicianWorkload
{
    public long TechnicianId { get; set; }
    public string TechnicianName { get; set; } = "";
    public int TotalAssigned { get; set; }
    public int OpenTickets { get; set; }
    public int OverdueTickets { get; set; }
    public int CompletedTickets { get; set; }
    public int ClosedTickets { get; set; }
    public int AvgResolutionHours { get; set; }
    public int AvgTargetHours { get; set; }
    public int AvgActualHours { get; set; }
    public int SlaCompliancePercent { get; set; }
    public int SlaBreachPercent { get; set; }
    // Tasks assigned to this person (technician->user mapped by email) — tracked
    // alongside ticket load so the workload view reflects task work too.
    public int OpenTasks { get; set; }
    public int OverdueTasks { get; set; }
    public int CompletedTasks { get; set; }
    public int TotalTasks { get; set; }
}

public class MonthlyTrend
{
    public string Month { get; set; } = "";
    public int Created { get; set; }
    public int Closed { get; set; }
}

public class CategorySlaBreakdown
{
    public string CategoryName { get; set; } = "";
    public int CategoryId { get; set; }
    public int TotalTickets { get; set; }
    public int CompliantTickets { get; set; }
    public int BreachedTickets { get; set; }
    public int SlaPercent { get; set; }
}

public class DashboardResponse
{
    public DashboardSummary Summary { get; set; } = new();
    public List<PriorityBreakdown> PriorityBreakdown { get; set; } = new();
    public List<CategoryBreakdown> CategoryBreakdown { get; set; } = new();
    public List<TechnicianWorkload> TechnicianWorkload { get; set; } = new();
    public List<MonthlyTrend> MonthlyTrend { get; set; } = new();
    public List<CategorySlaBreakdown> CategorySlaBreakdown { get; set; } = new();
}

// Full-width "Open Tickets by Business Unit" chart (new-system tickets only).
public class TicketsByBuDTO
{
    public string BusinessUnitName { get; set; } = "";
    public string? BusinessUnitCode { get; set; }
    public int Count { get; set; }
}

// Dynamic status-breakdown donut: every status present (GROUP BY STATUSNAME).
public class TicketsByStatusDTO
{
    public string StatusName { get; set; } = "";
    public int StatusId { get; set; }
    public int Count { get; set; }
}

// Section -> Category grouped breakdown (categories nested under each section).
public class SectionCategoryDTO
{
    public string SectionCode { get; set; } = "";
    public long SectionId { get; set; }
    public string CategoryName { get; set; } = "";
    public int Count { get; set; }
}

// KPI card drill-down: accurate (new-system) tickets behind a card, paged + bifurcated.
public class DrilldownSectionDTO
{
    public string SectionCode { get; set; } = "";
    public int Count { get; set; }
}
public class DrilldownTicketDTO
{
    public long WorkOrderId { get; set; }
    public string Title { get; set; } = "";
    public string SectionCode { get; set; } = "";
    public string BusinessUnit { get; set; } = "";
    public string StatusName { get; set; } = "";
    public string Assignee { get; set; } = "";
    public DateTime? CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
}
public class DrilldownResponse
{
    public List<DrilldownSectionDTO> BySection { get; set; } = new();
    public int Total { get; set; }
    public List<DrilldownTicketDTO> Tickets { get; set; } = new();
    public int Page { get; set; }
    public int PageSize { get; set; }
}
