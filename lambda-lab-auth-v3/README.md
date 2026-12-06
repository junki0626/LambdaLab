# λ Lab — authenticated version

## Included
- Existing λ Lab layout and category boards retained
- Email/password sign-up and login using Supabase Auth
- Display name stored in the user's Auth metadata
- Session persistence and logout
- Only signed-in users can create topics, comments, and file uploads
- Only the author of a topic can change its status
- Public read access remains enabled for topics, comments, and uploaded files

## Setup
1. Open your Supabase project.
2. In **Authentication → Sign In / Providers**, enable **Email**.
3. In **Project Settings → API**, copy the Project URL and anon/publishable key.
4. In `index.html`, replace:
   - `YOUR_SUPABASE_PROJECT_URL`
   - `YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY`
5. Open **SQL Editor** in the Supabase dashboard, paste all of `schema.sql`, and run it.
   - This script adds `user_id` columns to the existing v2 tables and replaces the old anonymous-write policies.
6. Deploy the updated `index.html`.

## Email confirmation
If email confirmation is enabled in Supabase, new users must verify their email before their first login. For local testing, you can temporarily disable email confirmation under Authentication settings.

## Notes
- Existing v2 topics/comments/files remain readable. Their `user_id` will be NULL because they were created before accounts existed.
- New topics, comments, and attachment records are linked to the authenticated user's UUID.
- Topic status can only be changed by the topic's creator.
- The `topic-files` bucket is public for downloading; anyone with a file URL can view uploaded files. Uploading requires login.
- This version does not include password reset, social login, profile editing, or account deletion.
