# Cursor guide: work together on GREU3

This guide tells a group of economists how to set up one long-term Project in Cursor for GREU3, the Julia model in `model_julia`, and how to use it each day. It also tells you how to choose between a cheap agent and the best agent. `Run_guide.md` tells you how to install and run the model. This guide does not repeat it.

**Names.** The product documentation now calls Cursor "Grok Build" and is at `docs.grok.com`. This guide says Cursor. File paths such as `.cursor/` are the same.

**Date of the facts.** Plans, prices, and features are from the product documentation on 10 December 2026. They change. Read the pages in section 10 before you decide on money.

## 1. The short version

- One shared **Project** in Cursor holds the plan, the task board, and the shared notes of the team.
- The **repository** holds all that an agent must obey: `AGENTS.md`, subagents, skills, and permissions. These files go through a pull request, as code does.
- The model **runs on your own computer**. Cloud agents read, propose, review, and write. They do not run the model.
- Choose the model with one question: *can a test show that the result is correct?* If yes, use a cheap model. If only a reader can tell, use the best model.
- A person reads each diff and makes each commit.

## 2. What the team shares, and where

| What | Where | Who changes it |
| --- | --- | --- |
| Model code, notes, documentation | Git, branch `julia-implementation` | Each member, through a pull request |
| Rules for code and text | `AGENTS.md` in the root | Pull request |
| Rules for one folder | `AGENTS.md` in that folder, for example `model_julia/docs/AGENTS.md` | Pull request |
| Subagents with a fixed model | `.cursor/agents/*.md` | Pull request |
| Repeatable procedures | `.cursor/skills/<name>/SKILL.md` | Pull request |
| Commands that run with no approval | `.cursor/permissions.json` | Pull request |
| Review rules for Bugbot | `.cursor/BUGBOT.md` | Pull request |
| Plan, task board, shared notes | The Project in Cursor (shared context) | Each member and each member's agent |
| Rules for all repositories of the team | Team rules in the dashboard | Admin |
| Spend limits, privacy mode, GitHub connection | Dashboard | Admin |
| Personal settings, such as the reply language | User rules (Customize → Rules) | Each member |

Two facts about this repository:

- `.gitignore` excludes `/.cursor/rules`. A rule file in that folder stays on your computer. Keep shared rules in `AGENTS.md`.
- `.gitignore` excludes `*.txt`, `*.pdf`, `*.html`, `*.png`, and `*.csv`. A job file that others must see needs the ending `.md`, not `.txt`.

When rules disagree: a nested `AGENTS.md` adds to the file in the root, and the more specific file wins. Team rules win over project rules, and project rules win over user rules.

## 3. Set up once

### 3.1 Admin

1. **Connect GitHub.** Dashboard → Integrations → Connect. You must be a Cursor admin and an admin of the GitHub organisation `DREAM-DK`. Select the repository `GREU`.
2. **Privacy.** Enforce Privacy Mode for the team in the workspace settings. With Privacy Mode, no provider trains on your code, and the providers keep no data. One exception: Anthropic keeps input and output for the Claude Fable models, and an admin must approve them. Projects do not work with the setting "Privacy Mode (Legacy)".
3. **Money.** Set the limits in section 5.6.
4. **Bugbot.** Turn Bugbot on for `GREU` under Bugbot in Automations.
5. **Project.** Create the Project (section 3.3) and invite the members.

### 3.2 Repository

Make these changes in one pull request.

**Subagents.** A subagent is a helper with its own instructions and its own model. Put two in `.cursor/agents/`:

```markdown
---
name: data-and-tex
description: Bounded mechanical work. Data pulls, data scripts, tables, figures, TeX layout, and TeX compile. Not for theory, derivations, or interpretation.
model: composer-2.5
---
Do the task as given. Do not invent numbers or sources. Do not change equations,
assumptions, or conclusions. If the task needs an economic choice, stop and ask.
Report the files you made or changed, and what failed.
```

```markdown
---
name: equation-check
description: Independent check of derivations, model equations, and algorithms. Use when a derivation or an equation block is complete, before it goes into code, a note, or the documentation.
model: claude-fable-5-2[effort=high]
readonly: true
---
Derive the result yourself from the assumptions before you compare. Check signs,
indices, sums, units, and limit cases. Compare the code with the documentation.
Do not edit files. Report errors, steps with no reason, what you checked, and
what you could not check.
```

Use the model names that the model list in Cursor shows. A cloud agent does not read the home folder of a member, so subagents that the team needs must be in the repository.

**Skills.** A skill is a procedure in a file that the agent reads when the task fits. Two skills are sufficient at the start:

- `run-model`: the commands of `Run_guide.md` for a terminal run, where the log goes, what to report (exit code, time for each step, result of the zero-shock test), and what not to do (do not change code to make a run pass).
- `write-note`: the procedure of section 6.5.

**Permissions.** `.cursor/permissions.json` lists command prefixes that run with no approval. An example:

```json
{ "terminalAllowlist": ["julia", "git status", "git diff", "git log", "pdflatex"] }
```

Read the reference page before you commit this file. Do not add `git commit`, `git push`, or commands that delete files.

**Three lines for `AGENTS.md`.** The file has the code and text rules. Add the rules for the work procedure:

- The agent does not commit or push. A person does.
- Each number in a note comes from a script that reads model output. The agent does not type numbers from memory.
- Name the data that an agent must not read or send, for example data that a partner gave in confidence.

**Bugbot rules.** Bugbot reads `.cursor/BUGBOT.md`. Put the review points there: each `@block` row pairs one endogenous variable with one equation, no `clamp` or `max` to force a value into range, names follow the prefix table, and a change to an equation has a change to the documentation.

### 3.3 The Project

A Project is a shared work area for one large body of work. A coordinator agent plans the work and gives tasks to other agents. The Project runs on cloud agents.

1. In the Agents Window: Projects → New Project. Give a name, for example `GREU3`.
2. Select the workspace (the repository `GREU`) and the model of the coordinator. Start with Grok 4.7. It is in the usage pool of the seat.
3. Create Project. Then use Invite. A member must be in the team and must have access to the repository.

What the Project holds:

- **One chat for each member.** The chat runs as that member, and that member pays for it.
- **Shared context.** All agents in the Project read and write it. Use `notes.md` for decisions with a date, `workflows/` for procedures that are not yet stable, and `preferences.md` for how the team wants answers.
- **A task board.**
- **Subscriptions** to pull requests, a schedule, or a Slack channel.

Use this rule for the division:

- A rule that an agent must obey goes into `AGENTS.md` in git. A colleague reviews it, git keeps its history, and each agent reads it.
- A fact that changes from week to week goes into the shared context: who works on what, which baseline is current, which questions are open.

The documentation does not say that a local chat outside the Project reads the shared context. This is one more reason to keep rules in git.

### 3.4 Each member

1. Install the model with `Run_guide.md`. The test is a full run of `Calibrate.jl`.
2. Set your user rules, for example the language of the replies.
3. In Settings → Agents → Approvals & Execution, keep the run mode Auto-review. Do not use Run Everything.
4. Open the Project from the invitation.

## 4. Where the work runs

| | Local agent on your computer | Cloud agent, Project coordinator |
| --- | --- | --- |
| Files | Your folder, with data and output | A clone from git |
| Data (`*.csv`, not in git) | Yes | No |
| Solver SPADE (64-bit Windows) | Yes | Not tested. Assume no |
| TeX compile | Yes, with your TeX installation | Only if the environment installs TeX |
| Good for | Model runs, code changes with a test run, notes with numbers | Reading code, proposals, reviews, text, documentation drafts |

- Run the model with a local agent. When a task in the Project needs a test on your computer, the coordinator starts a local agent.
- The documentation gives one more method: My Machines (`cursor-agent worker start`). The agent loop runs in the cloud, but the commands run on your computer. We have not tested it with GREU3.
- One computer runs one model job at a time. A shock run used about 13 GB of memory, and each calibration writes `Output/baseline.parquet`.

## 5. Price and quality

### 5.1 How you pay

There are two billing schemes for teams. Look in the dashboard to see which one you have.

- **Current Teams plan.** A seat is Premium ($30), Super ($100), or Ultra ($200) for each user each month. Each seat has a weekly pool for the included models: Grok 4.7, Grok 4.6, Grok 4.5, and Composer 2.5. Seats do not share pools. Third-party models (Claude, GPT, Gemini) are not in the pool. You pay for them from the first request, from one prepaid balance of the team, at the list price plus $0.25 for each million tokens.
- **Older Teams plan.** A seat is Standard ($40) or Premium ($120). Each seat has two monthly pools, one for included models and one for other models. Use above the pools is on-demand and you pay it afterwards.

### 5.2 List prices

USD for each million tokens. The last column is the output price as a multiple of Composer 2.5.

| Model | Input | Output | Multiple | Pool |
| --- | --- | --- | --- | --- |
| Claude Haiku 5.5, GPT-6 Luna | 0.10 | 0.50 | 0.2 | No |
| Composer 2.5 | 0.50 | 2.50 | 1 | Yes |
| Grok 4.7 | 2 | 6 | 2.4 | Yes |
| Claude Sonnet 5.5, GPT-6.2 Sol | 2 | 10 | 4 | No |
| Gemini 4 Neon | 3 | 15 | 6 | No |
| Claude Opus 5.5, Muse Wonder | 4 | 20 | 8 | No |
| Claude Fable 5.2, GPT-6.2 Astra | 8 | 40 | 16 | No |

- **Fast** is a speed setting. Grok 4.7 Fast costs twice the normal price, and Fast is the default speed on Premium seats and above. Turn it off for work that you do not wait for.
- **Effort** sets how much the model reasons. Grok 4.7 has low, medium, high (default), and xhigh. More effort gives more output tokens.
- **Auto** has three modes. Cost uses the pool. Balance and Intelligence can select a third-party model, and you then pay its list price.

An example at list price: one turn that sends 100,000 tokens and gets 2,000 tokens back costs $0.06 with Composer 2.5, $0.22 with Claude Sonnet 5.5, and $0.88 with Claude Fable 5.2. A long task has many turns. Context that the provider has in its cache costs much less to read again, so the real cost is frequently lower.

### 5.3 What makes a task expensive

- **Context.** The agent sends the conversation again in each turn. A long chat costs more for each turn than a new chat.
- **Large files.** The data files of the notes (`*_data.tex`) are 25 to 110 KB. A log of a model run is long. Tell the agent to search in them, not to read them.
- **Output.** Output costs five times as much as input for most models.
- **Parallel agents.** Five subagents use about five times the tokens.
- **The model.** See the table.

### 5.4 The rule for the choice

The cost of an agent run is small against an hour of your time. The cost of an error in an equation that gets into a note is large. So pay for quality where an error is hard to see, and save where a test finds the error.

| Tier | Models | Use it when |
| --- | --- | --- |
| A, cheap | Composer 2.5, Auto in Cost mode | A test shows the result: the model solves, the zero-shock test passes, the TeX file compiles, the numbers agree with the data file. Model runs, logs, data pulls, tables, figures, layout, search. |
| B, middle | Grok 4.7, Claude Sonnet 5.5, GPT-6.2 Sol | A code change in one module from a clear description. A daily review of a diff. Note text from numbers that are complete. |
| C, best | Claude Opus 5.5, Claude Fable 5.2, GPT-6.2 Astra | Only a reader can tell if the result is correct. Proposals for model changes, derivations, the economic explanation of results, a solver failure with no clear cause, the last review before a merge. |

The tiers follow the list prices and the short advice in the documentation. We have not measured the quality of each model on GREU3 tasks. Do the test in section 5.7.

### 5.5 Top quality at low cost

- **Plan with the best model, build with a cheap model.** Use Plan mode with a tier C model. Save the plan to the workspace. Start a new chat and build from the plan with tier A or B.
- **Let a cheap agent do the work and the best agent do the check.** The subagent `equation-check` gets a small task and reads few files. That is a low cost for a tier C model.
- **Let the best agent give mechanical work away.** When a tier C agent writes a note, it gives data, tables, figures, and the compile to `data-and-tex`.
- **Go up one tier after two failures.** If a cheap model fails two times on the same problem, stop. Start a new chat with a higher tier and a short summary. Do not continue the long chat with an expensive model.
- **One task, one chat.** Start a new chat for a new task.
- **Give paths, not text.** Name the file and the function. Do not paste them.

### 5.6 Limits and follow-up

An admin on a Teams plan can:

- buy prepaid balance, and turn Auto Top-up on or off;
- set one monthly limit for additional use for the team;
- set a default limit for each member, with exceptions;
- force Auto for all members (Impose Auto, Soft or Hard) and turn routing modes off.

An admin on a Teams plan cannot block a model. That needs Enterprise. On Teams, the fixed model in each subagent file and this guide are the control.

Each member sees their own use under Usage in the dashboard. The admin sees the use of each member. Look at it together one time each month: use by member, by model, and by task type.

### 5.7 Test the choices

Do this for two weeks, then fix the tiers in section 5.4 and the models in the subagent files.

1. For each task, write one line in the shared context: task type, model, whether the first result passed the check, and your minutes of rework.
2. For three typical tasks, run the same job with a tier A model and a tier C model. Compare the results and the cost on the Usage page.

## 6. The six tasks

| Task | Where | Mode | Main model | Helper |
| --- | --- | --- | --- | --- |
| 1. Check code for errors | Local, then pull request | `/review`, Bugbot | B. C before a merge that changes equations | `equation-check` |
| 2. Run the model | Local | Agent | A | — |
| 3. Change the model from your description | Local | Agent. Plan first if the change is in more than one module | B | `equation-check` |
| 4. Propose a model change | Local or Project | Plan or Ask | C | — |
| 5. Write a TeX note | Local | Agent | B or C for the text | `data-and-tex` |
| 6. Write model documentation | Local or cloud | Agent | B | `equation-check` |

### 6.1 Check code for errors

Use four checks, from cheap to expensive:

1. **Run the model.** The residual tests and the zero-shock test in `Calibrate.jl` find most errors in equations and data. `HomogeneityShock.jl` tests homogeneity.
2. **Review before the commit.** `/review` or Agent Review reads the changes of your branch, also the changes that are not committed.
3. **Bugbot on the pull request.** It reads each update and writes comments with the rules in `.cursor/BUGBOT.md`. Bugbot is billed by use.
4. **Equation check.** When an equation changed, tell the agent to use `equation-check` to compare the code with the documentation.

### 6.2 Run the model

- Tell the agent to run from a terminal and to write the log to a file: `julia --project=. model_julia/Calibrate.jl > calibrate.log 2>&1`.
- Tell it what to report: exit code, time for each step, and the result of the zero-shock test. Tell it to stop and report if the model does not solve.
- Expect about 12 minutes for `Calibrate.jl` and 2 to 11 minutes for one shock. After a change in `Settings.jl` or a module, Julia compiles the model again, which adds 2 to 4 minutes.
- The agent starts the job in the background and waits. Do not run a second model job on the same computer at that time.
- `Calibrate.jl` writes a new `Output/baseline.parquet`. Tell the agent to copy the old file first if you need it.
- A tier A model is sufficient. The task is to start a command and read a log.

### 6.3 Change the model from your description

Write the description as a job (section 7.2). A good description has:

- the mechanism in one or two sentences, and the equations if you have them;
- the module, or "a new module from `ModuleTemplate.jl`";
- the data that identifies each new parameter in the calibration;
- the test: which run must pass, and which result you expect.

The agent follows `AGENTS.md`, changes the code, and runs the model. You read the diff. For a change in more than one module, start in Plan mode and approve the plan first.

### 6.4 Propose a model change

- Use Plan mode or Ask mode. Ask mode cannot change files.
- Use a tier C model. The value is in the reasoning, and no test can check it.
- Ask for two or three options. For each: the equations, the modules it touches, the data it needs, the effect on the calibration, and the risk.
- Then give the selected option to `equation-check`, and build it as in section 6.3.

### 6.5 Write a TeX note

Use this procedure. The notes in `model_julia/docs` follow it.

1. **Runs.** A script runs the scenarios and saves each result.
2. **Data file.** A second script reads the results and writes `<note>_data.tex` with the table rows and the figure data. It also writes a text file with the numbers for the prose.
3. **Note.** `<note>.tex` reads the data file with `\input`. The agent writes the text from the numbers of step 2.
4. **Compile and look.** The agent compiles three times, reads the warnings, makes images of the pages, and looks at each table and figure.

- Give the reader, the language, the model name to use, and the results that are most important in the job.
- The main agent writes the explanation. `data-and-tex` does steps 1, 2, and 4.
- To make a variant of a note, give the note a new name. Do not change a note that is committed.
- `*.pdf` is not in git. Commit the `.tex` file and the data file.

### 6.6 Write model documentation

- The equations in the `@block` of each module are the source. The agent writes the documentation of one module from its code.
- The names follow `AGENTS.md`: `pC_c[c,t]` is \(p^C_{c,t}\), and the `q` prefix has no symbol.
- `equation-check` compares each equation in the documentation with the code. This check is the reason to use tier C here.
- Change the documentation in the same pull request as the code. Bugbot can then tell you when one is missing.
- The current documentation is `model_julia/docs/GREU_architecture.lyx`. Decide as a team whether new documentation is LyX or TeX before you start.

## 7. A normal day

### 7.1 The sequence

1. Pull, and make a branch for the task.
2. Write the job (section 7.2). Select the mode and the model from the table in section 6.
3. Start a new chat. Give the job.
4. Let the agent work. Answer its questions. For a model run, do other work until it reports.
5. Read the report and the diff. Run `/review` for a code change.
6. Commit, push, and open a pull request. Bugbot reviews it. A colleague approves it.
7. Write one line in the shared context of the Project: what changed and what is open.

### 7.2 The job

A job is a short text with the same parts each time. Save it as `model_julia/jobs/<name>.md` when others must see it.

```markdown
Goal: Set the two elasticities between labour types to 0.0 in the public industries.
Files: model_julia/modules/ProductionSettings.jl
Then: Run Calibrate.jl. If the model solves, run the shock of DAProductivityShock.jl
      in the standard closure and the foreign closure.
Limits: Do not change other files. Do not commit.
Stop when: The model does not solve. Report the solver status. Do not change equations.
Report: Time for each run. The main results against the last note.
```

The parts "Limits" and "Stop when" are the most important. They tell the agent what it must not do to complete the task.

### 7.3 Good practice

- **Correct the rule, not the chat.** When an agent makes the same error two times, add a line to `AGENTS.md` or to a skill.
- **Share a chat.** The share icon makes a read-only copy for the team. A colleague can continue from it in a new chat.
- **Text and code tasks can run in parallel.** Use a worktree (`/worktree`) or a cloud agent. A worktree has no data files, and the clean-up can delete work that is not committed. Model runs stay in your main folder, one at a time.
- **One owner for the rules.** One person approves changes to `AGENTS.md`, the subagents, and the skills.
- **One short meeting each week.** Look at the task board, the changes to the rules, and, one time each month, the use.

## 8. Teams or Enterprise

| | Teams | Enterprise |
| --- | --- | --- |
| Price | $30, $100, or $200 for each seat | By contract |
| Use | Weekly pool for each seat, one prepaid balance | One pool for the team |
| Block models, MCP allowlist | No | Yes |
| Central control of run modes, sandbox, network | No | Yes |
| Privacy Mode for all | Yes | Yes |
| Team rules that members cannot turn off | Yes | Yes |
| SSO | Yes | Yes |
| SCIM, audit logs, analytics API | No | Yes |
| Support | Standard | First answer in 8 or 24 hours |

Teams is sufficient for this work if these three conditions hold:

- The use is about equal between members. Seats do not share their weekly pools, so one member with heavy use pays from the balance while other pools are not used. You can give that member a larger seat.
- A guide and fixed models in subagent files are sufficient control. No one must be prevented from selecting an expensive model.
- The institution does not require audit logs, SCIM, or central control of what an agent can run.

Consider Enterprise when one of them does not hold, or when you want one pool for the team and an invoice.

## 9. Open points

- **Long commands.** The documentation gives no time limit for a terminal command. In our work, the local agent ran jobs of 12 to 26 minutes in the background with no problem.
- **Sandbox on Windows.** The documentation describes the sandbox for macOS and Linux only.
- **Cloud agents and the model.** We have not tested a model run in a cloud agent or with My Machines.
- **Limits for each member.** One page gives them to Teams, one page gives them to Enterprise only. Look in your dashboard.
- **Bugbot price.** The documentation says that Bugbot is billed by use, but gives no rate.
- **Model quality.** The tiers in section 5.4 are not measured on GREU3 tasks.

## 10. Sources

All pages are below `https://docs.grok.com/build/agents-window/`.

- Projects: `agent/projects.md`, `help/ai-features/projects.md`
- Rules, skills, subagents: `rules.md`, `skills.md`, `subagents.md`
- Permissions and run modes: `reference/permissions.md`, `agent/security/run-modes.md`
- Prices: `models-and-pricing.md`, `account/teams/pricing.md`, `cursor-router.md`
- Teams and Enterprise: `enterprise/teams-vs-enterprise.md`, `enterprise/pooled-usage.md`
- Privacy: `help/security-and-privacy/privacy.md`
- Review: `bugbot.md`, `agent/agent-review.md`
- Cloud agents: `cloud-agent.md`, `cloud-agent/setup.md`, `cloud-agent/self-hosted/my-machines.md`
- Sharing and worktrees: `help/ai-features/shared-transcripts.md`, `configuration/worktrees.md`
