DROP POLICY IF EXISTS "Anyone can view skills" ON public.skills;
DROP POLICY IF EXISTS "Authenticated users can view skills catalog" ON public.skills;
CREATE POLICY "Authenticated users can view skills catalog"
ON public.skills FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.user_roles AS ur
    WHERE ur.user_id = (SELECT auth.uid())
  )
);

DROP POLICY IF EXISTS "Authenticated users can view mock test prompts" ON public.mock_test_questions;
DROP POLICY IF EXISTS "Users can view active mock test prompts" ON public.mock_test_questions;
CREATE POLICY "Users can view active mock test prompts"
ON public.mock_test_questions FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.opportunities AS o
    WHERE o.id = mock_test_questions.opportunity_id
      AND o.opportunity_type = 'mock_test'::public.opportunity_type
      AND o.is_active IS TRUE
  )
);

DROP POLICY IF EXISTS "Anyone can view comments" ON public.comments;
DROP POLICY IF EXISTS "Users can view comments on accessible posts" ON public.comments;
CREATE POLICY "Users can view comments on accessible posts"
ON public.comments FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.posts AS p
    WHERE p.id = comments.post_id
  )
);

DO $$
DECLARE
  skills_qual text;
  questions_qual text;
  comments_qual text;
BEGIN
  SELECT qual INTO skills_qual
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'skills'
    AND policyname = 'Authenticated users can view skills catalog';
  SELECT qual INTO questions_qual
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'mock_test_questions'
    AND policyname = 'Users can view active mock test prompts';
  SELECT qual INTO comments_qual
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'comments'
    AND policyname = 'Users can view comments on accessible posts';

  IF skills_qual IS NULL OR lower(skills_qual) NOT LIKE '%user_roles%' THEN
    RAISE EXCEPTION 'Skills catalog policy is missing its membership check';
  END IF;
  IF questions_qual IS NULL OR lower(questions_qual) NOT LIKE '%opportunities%'
     OR lower(questions_qual) NOT LIKE '%mock_test%'
     OR lower(questions_qual) NOT LIKE '%is_active%' THEN
    RAISE EXCEPTION 'Mock test question policy is missing active opportunity scoping';
  END IF;
  IF comments_qual IS NULL OR lower(comments_qual) NOT LIKE '%posts%'
     OR lower(comments_qual) NOT LIKE '%post_id%' THEN
    RAISE EXCEPTION 'Comment policy is missing visible-post scoping';
  END IF;
END $$;