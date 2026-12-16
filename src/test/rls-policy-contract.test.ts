import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const policyMigration = readFileSync(
  "drizzle/migrations/0000_scope_selected_rls_read_policies.sql",
  "utf8",
);

const getPolicyBlock = (name: string) => {
  const start = policyMigration.indexOf(`CREATE POLICY "${name}"`);
  if (start === -1) return "";

  const end = policyMigration.indexOf(";", start);
  return end === -1 ? policyMigration.slice(start) : policyMigration.slice(start, end);
};

describe("selected row-level access policies", () => {
  it("limits the skills catalog to users with an app role", () => {
    const policy = getPolicyBlock("Authenticated users can view skills catalog");

    expect(policy).toContain("TO authenticated");
    expect(policy).toContain("FROM public.user_roles AS ur");
    expect(policy).not.toMatch(/USING\s*\(\s*true\s*\)/i);
  });

  it("limits questions to active mock-test opportunities", () => {
    const policy = getPolicyBlock("Users can view active mock test prompts");

    expect(policy).toContain("FROM public.opportunities AS o");
    expect(policy).toContain("'mock_test'::public.opportunity_type");
    expect(policy).toContain("o.is_active IS TRUE");
  });

  it("limits comments to posts the reader can access", () => {
    const policy = getPolicyBlock("Users can view comments on accessible posts");

    expect(policy).toContain("FROM public.posts AS p");
    expect(policy).toContain("p.id = comments.post_id");
    expect(policy).not.toMatch(/USING\s*\(\s*true\s*\)/i);
  });
});