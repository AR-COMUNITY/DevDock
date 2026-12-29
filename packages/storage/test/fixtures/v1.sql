-- Schema version 1 with one workspace. Frozen: never regenerate.
CREATE TABLE "workspaces" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "created_at" INTEGER NOT NULL, "sort_order" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "environments" ("id" TEXT NOT NULL, "project_id" TEXT NOT NULL REFERENCES projects (id) ON DELETE CASCADE, "name" TEXT NOT NULL, "kind" TEXT NOT NULL, "remote_ref" TEXT NULL, "sort_order" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("project_id", "name"));
CREATE TABLE "projects" ("id" TEXT NOT NULL, "workspace_id" TEXT NOT NULL REFERENCES workspaces (id) ON DELETE CASCADE, "slug" TEXT NOT NULL, "name" TEXT NOT NULL, "icon_key" TEXT NOT NULL, "color" INTEGER NOT NULL, "domain" TEXT NULL, "pinned" INTEGER NOT NULL DEFAULT 0 CHECK ("pinned" IN (0, 1)), "archived_at" INTEGER NULL, "default_env_id" TEXT NULL REFERENCES environments (id) ON DELETE SET NULL, "sort_order" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("workspace_id", "slug"));
CREATE TABLE "connections" ("id" TEXT NOT NULL, "provider" TEXT NOT NULL, "external_account_id" TEXT NOT NULL, "scope_id" TEXT NOT NULL DEFAULT '', "label" TEXT NOT NULL, "secret_ref" TEXT NULL UNIQUE, "state" TEXT NOT NULL, PRIMARY KEY ("id"), UNIQUE ("provider", "external_account_id", "scope_id"));
CREATE TABLE "workspace_connections" ("workspace_id" TEXT NOT NULL REFERENCES workspaces (id) ON DELETE CASCADE, "connection_id" TEXT NOT NULL REFERENCES connections (id) ON DELETE CASCADE, PRIMARY KEY ("workspace_id", "connection_id"));
CREATE TABLE "resources" ("id" TEXT NOT NULL, "connection_id" TEXT NOT NULL REFERENCES connections (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "remote_id" TEXT NOT NULL, "safe_name" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("connection_id", "kind", "remote_id"));
CREATE TABLE "bindings" ("environment_id" TEXT NOT NULL REFERENCES environments (id) ON DELETE CASCADE, "resource_id" TEXT NOT NULL REFERENCES resources (id) ON DELETE RESTRICT, "role" TEXT NOT NULL, PRIMARY KEY ("environment_id", "resource_id", "role"));
CREATE TABLE "deployments" ("resource_id" TEXT NOT NULL REFERENCES resources (id) ON DELETE CASCADE, "remote_id" TEXT NOT NULL, "environment_id" TEXT NULL REFERENCES environments (id) ON DELETE SET NULL, "ref" TEXT NULL, "sha" TEXT NULL, "message" TEXT NULL, "state" TEXT NOT NULL, "is_live" INTEGER NOT NULL DEFAULT 0 CHECK ("is_live" IN (0, 1)), "started_at" INTEGER NOT NULL, "duration_ms" INTEGER NULL, PRIMARY KEY ("resource_id", "remote_id"));
CREATE TABLE "activities" ("workspace_id" TEXT NOT NULL REFERENCES workspaces (id) ON DELETE CASCADE, "event_key" TEXT NOT NULL, "object_id" TEXT NULL, "time" INTEGER NOT NULL, "kind" TEXT NOT NULL, "safe_summary" TEXT NOT NULL, PRIMARY KEY ("workspace_id", "event_key"));
CREATE INDEX projects_by_workspace ON projects (workspace_id, archived_at, sort_order);
CREATE INDEX bindings_by_resource ON bindings (resource_id);
CREATE INDEX deployments_by_time ON deployments (resource_id, environment_id, started_at);
CREATE INDEX activities_by_time ON activities (workspace_id, time);
INSERT INTO workspaces VALUES ('w1', 'Old workspace', 1767000000000, 0);
INSERT INTO projects (id, workspace_id, slug, name, icon_key, color, sort_order) VALUES ('p1', 'w1', 'old', 'Old project', 'O', 4294967295, 0);
INSERT INTO environments (id, project_id, name, kind, sort_order) VALUES ('e1', 'p1', 'Production', 'production', 0);
UPDATE projects SET default_env_id = 'e1';
PRAGMA user_version = 1;
