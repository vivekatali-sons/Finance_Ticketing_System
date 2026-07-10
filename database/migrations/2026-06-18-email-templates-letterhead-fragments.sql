-- ============================================================================
-- Convert the Finance_EmailTemplate bodies from full HTML documents into
-- CONTENT FRAGMENTS. The surrounding Ali & Sons letterhead (header band with
-- cid:finance-logo + sign-off / disclaimer footer) is now applied centrally by
-- FinanceEmailLetterhead.Wrap() at enqueue time, so each template should carry
-- ONLY its inner content. Same {{tokens}} as before.
--
-- Overwrites the 7 seed rows (UpdatedBy='letterhead'). Re-runnable.
-- ============================================================================

DECLARE @Frag NVARCHAR(MAX) = N'<h2>{{Heading}}</h2>
<p>{{Intro}}</p>
<div class="card">{{Rows}}</div>
{{Extra}}
<p style="margin-top:18px;"><a href="{{CtaUrl}}" class="btn">{{CtaLabel}}</a></p>';

EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TaskAssigned',        N'Task assigned: {{TaskTitle}}',                 @Frag, 1, 'letterhead';
EXEC dbo.usp_FinanceEmailTemplate_Upsert 'ApprovalRequired',    N'Approval needed: {{TaskTitle}}',               @Frag, 1, 'letterhead';
EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TaskApproved',        N'Task approved: {{TaskTitle}}',                 @Frag, 1, 'letterhead';
EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TaskRejected',        N'Task sent back: {{TaskTitle}}',                @Frag, 1, 'letterhead';
EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TicketAssigned',      N'Ticket assigned: {{TicketTitle}}',             @Frag, 1, 'letterhead';
EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TicketResolved',      N'Ticket resolved: {{TicketTitle}}',             @Frag, 1, 'letterhead';
EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TicketStatusChanged', N'Ticket #{{TicketId}} status updated: {{Status}}', @Frag, 1, 'letterhead';
GO
