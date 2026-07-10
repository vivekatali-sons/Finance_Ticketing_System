namespace Finance.GraphPoller.Models;

/// <summary>
/// Result of handing one inbound email to the ingest SPs:
///   Threaded   → reply appended to an existing ticket's Conversations (token
///                match, or same sender + subject on a still-open ticket).
///   Duplicate  → same Graph message id already ingested. No-op.
///   NoMatch    → couldn't correlate to any ticket.
///   Created    → no match, so a new Unassigned ticket (status 600, awaiting
///                triage) was created from the email.
///   Skipped    → the DB sender policy (Finance_PollerSetting) excluded this
///                sender, so no ticket was created.
/// </summary>
public enum IngestResult { Threaded, Duplicate, NoMatch, Created, Skipped }

public sealed record IngestOutcome(IngestResult Result, long? WorkOrderId, long? ConversationId);
