# AGENTS.md - Agent Guidelines for jim-skills

This repository contains personal skills following the [Agent Skills specification](https://agentskills.io/specification).

## SKILL.md Format (Required)

A skill is a directory with `SKILL.md` containing YAML frontmatter + Markdown:

```yaml
---
name: skill-name           # kebab-case, max 64 chars, matches directory
description: What skill does AND when to use it (max 1024 chars)
compatibility: Environment requirements (optional, max 500 chars)
metadata:
  version: "1.0"           # author, version, etc.
---
```

### Required Frontmatter Fields
| Field | Constraints |
|-------|-------------|
| `name` | Lowercase a-z, hyphens only. No leading/trailing/consecutive hyphens. Must match directory name. |
| `description` | Describe what AND when to use it. |

### Structure
```
skill-name/
├── SKILL.md          # Required: metadata + instructions
├── scripts/          # Optional: executable code
├── references/       # Optional: documentation
├── assets/           # Optional: templates, resources
```

### Best Practices
- Keep SKILL.md under 500 lines
- Use progressive disclosure: load refs only when needed
- Validate with: `npx skills-ref validate ./skill-name`

## Repository Structure

```
jim-skills/
├── AGENTS.md                   # This file
├── skill-1     /               # a skill
│   ├── SKILL.md                # Full setup instructions
│   ├── references/
│   ├── scripts/
│   └── assets/
└── skill-2/                    # another skill
    ├── SKILL.md                
    ├── scripts/
    ├── references/    
    └── assets/
    
```

## Commands

### Check Installations
```bash
git --version
```

## Code Style Guidelines

### Shell Scripts
- POSIX syntax in `.sh` files, PowerShell in `.ps1`
- Include `set -e` for error handling
- Use descriptive variable names

### Markdown
- ATX headers (`#`, `##`, `###`)
- Fenced code blocks with language hints (` ```bash `)
- Tables for structured data

### YAML/JSON
- 2-space indentation for YAML
- Validate syntax before committing

### Naming
- Skill directories: `kebab-case`
- SKILL.md: uppercase in skill root
- References: lowercase in `references/`
- Scripts: descriptive names

### General
- No TODOs/FIXMEs in production
- Keep SKILL.md as source of truth
- Version in frontmatter metadata

## Error Handling

### Shell
```bash
set -e
command --version || exit 1
```

### Safe to Commit
- SKILL.md files
- scripts/ and assets/
- This AGENTS.md

## Workflow: Create New Skill

1. Create directory: `skill-name/` (kebab-case)
2. Create `SKILL.md` with frontmatter
3. Add `scripts/`, `references/`, `assets/` as needed
4. Validate: `npx skills-ref validate ./skill-name`


## Testing

No unit tests. Verify by:
1. Running setup commands
2. Checking service status via curl
3. Manual verification

## Working with This Repo

When modifying skills:
1. Read SKILL.md first
2. Follow code style above
3. Verify commands work
4. Update version in frontmatter if breaking changes
5. Validate with skills-ref

When creating new skills:
1. Follow workflow above
2. Test end-to-end
3. Validate with skills-ref
