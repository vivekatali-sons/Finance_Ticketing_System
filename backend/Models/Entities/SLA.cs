namespace TicketingSystem.API.Models.Entities;

public class SLADefinition
{
    public long SLAId { get; set; }
    public string? SLAName { get; set; }
    public long? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public long? SubCategoryId { get; set; }
    public string? SubCategoryName { get; set; }
    public int ResolutionDays { get; set; }
    public int ResolutionHours { get; set; }
    public bool IsActive { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? ModifiedDate { get; set; }
}

public class Holiday
{
    public int HolidayId { get; set; }
    public DateTime HolidayDate { get; set; }
    public string? Description { get; set; }
    public DateTime? CreatedDate { get; set; }
}

public class WorkingHours
{
    public int Id { get; set; }
    public TimeSpan StartTime { get; set; } = new TimeSpan(9, 0, 0);  // 9:00 AM
    public TimeSpan EndTime { get; set; } = new TimeSpan(18, 0, 0);   // 6:00 PM
    public bool MondayWorking { get; set; } = true;
    public bool TuesdayWorking { get; set; } = true;
    public bool WednesdayWorking { get; set; } = true;
    public bool ThursdayWorking { get; set; } = true;
    public bool FridayWorking { get; set; } = true;
    public bool SaturdayWorking { get; set; } = false;
    public bool SundayWorking { get; set; } = false;
}
