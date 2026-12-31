# FYP Buddy

I was a solo student and couldn't find a final-year project partner, so I built this for University of Lahore students.

Live: https://fyp-buddy.netlify.app/

## Features
- Sign-up limited to UOL student emails
- Profiles with skills, interests, free time and optional photo
- Match suggestions with reasons
- Buddy requests and teams of up to 3
- Contacts visible only to teammates (row-level security)
- Report, block and delete account

## Built with
HTML, CSS, JavaScript, Supabase (auth, database, storage, Edge Functions) and Netlify. Built with help from an AI assistant.

## Setup
1. In Supabase, run: schema.sql, update.sql, safety.sql, uol.sql, notices.sql, photos.sql
2. Deploy alerts.ts as an Edge Function, add its secrets and a webhook on the notices table
3. Put your own project URL and publishable key in index.html (and your URL in photos.sql)
4. Upload index.html to Netlify
