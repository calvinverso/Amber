# Triage labels

The skills name five triage roles. In this repo each role is a value of the `Triage` select on the Notion Tasks database, spelled the same as the role.

| Role used by the skills | `Triage` value in Notion | Meaning                                    |
| ----------------------- | ------------------------ | ------------------------------------------ |
| `needs-triage`          | `needs-triage`           | Maintainer needs to evaluate this issue    |
| `needs-info`            | `needs-info`             | Waiting on reporter for more information   |
| `ready-for-agent`       | `ready-for-agent`        | Fully specified, an agent can do it alone  |
| `ready-for-human`       | `ready-for-human`        | Requires human implementation              |
| `wontfix`               | `wontfix`                | Will not be actioned                       |

When a skill mentions a role (e.g. "apply the AFK-ready triage label"), set `Triage` to the matching value.
