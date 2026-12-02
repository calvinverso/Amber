# Issue tracker: Notion Tasks

Specs and tickets for this repo live as cards in the Notion **Tasks** database (`collection://7762d42d-c57e-4399-92b4-4565020e3bd5`), never as files in the repo. Every Amber card sets **Project = Amber 1.0** (`https://app.notion.com/p/42a835b175d881c08322d0b2d9cbe20d`).

## Conventions

- Card ID is the `Task ID`, shown as VRS-123. The branch name equals the card ID.
- Follow the naming and card rules in the Tasks database description (verb-first titles, one outcome per card, steps as a checklist unless a step needs its own card).
- A **spec** is one card; the spec text is the card body.
- A **ticket** from a spec is a child card with `Parent Task` = the spec card.
- Triage role goes in the `Triage` select (see `triage-labels.md`). Workflow state stays in `Task Status`.
- Blocking uses the `Blocked by` / `Blocking` relations.
- Conversation goes in card comments (Notion create-comment tool), not in the body.
- Every card Claude creates or edits follows the global rule on the two gray 🤖 lines. They stay the last lines of the body; anything added goes above them.

## Operations

- **Fetch a ticket**: query Tasks in rows mode with `Task ID` = the number (VRS-123 → 123), then fetch the returned URL. Read comments with the Notion get-comments tool. A Notion URL can be fetched directly.
- **List issues**: query Tasks in rows mode with `Project` contains Amber 1.0 and `Task Status` not in the complete group (Done, Archived), sorted by `Created time` ascending. **Unlabeled** means `Triage` is empty. Skip wayfinder cards (body starts with `Wayfinder:`).
- **Publish**: create a card with Project = Amber 1.0, `Task Status = Inbox` and `Triage = needs-triage`, unless the skill says otherwise (to-tickets uses `ready-for-agent`).
- **Apply a label**: set the `Triage` select. **Remove a label**: clear it.
- **Comment**: add a page comment on the card. Triage's disclaimer and agent briefs go here too.
- **Sub-issue**: set `Parent Task` on the child card.
- **Close**: finished work → `Task Status = Done`. Won't do or out of scope → `Task Status = Archived`.
- **PRs**: this tracker doesn't close work through PRs. Once the branch is verified and merged, close the card as Done.

## Wayfinding operations

Used by `/wayfinder`. The type of a map or ticket is the first line of its card body, never a `Triage` value.

- **Map**: a card whose body starts with `Wayfinder: map`, followed by the map body (Destination / Notes / Decisions so far / Not yet specified / Out of scope). The user passes the map by VRS ID or URL.
- **Child ticket**: a card with `Parent Task` = the map card, whose body starts with `Wayfinder: research`, `Wayfinder: prototype`, `Wayfinder: grilling` or `Wayfinder: task`, then the question. Each ticket is one agent session, so it gets its own card and a `Size`. Titles start with a verb ("Decide…", "Research…").
- **Blocking**: the `Blocked by` relation. A ticket is unblocked when every card it lists is closed (Done or Archived).
- **Frontier**: children of the map with `Task Status` in the to-do group (Inbox, Backlog, Next Action), unblocked, with `Person` empty. Lowest VRS number first.
- **Claim**: set `Person` to the user and `Task Status = In Progress` before any work.
- **Resolve**: post the answer as a comment on the ticket, set `Task Status = Done`, then append a pointer (ticket name linked, plus a one-line gist) to the map's Decisions so far.
- **Out of scope**: set `Task Status = Archived` and add one line to the map's Out of scope section.
