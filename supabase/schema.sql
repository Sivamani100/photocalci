-- Run this in your Supabase SQL Editor

-- Enable Row Level Security on both tables
-- Table: persons
CREATE TABLE IF NOT EXISTS persons (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,              -- e.g., "rahul"
  display_name TEXT NOT NULL,             -- e.g., "Rahul" (original casing)
  photo_count INTEGER DEFAULT 0,          -- total photos captured
  first_seen TIMESTAMPTZ DEFAULT NOW(),
  last_seen TIMESTAMPTZ DEFAULT NOW()
);

-- Table: captures
CREATE TABLE IF NOT EXISTS captures (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  person_name TEXT NOT NULL REFERENCES persons(name) ON DELETE CASCADE,
  file_name TEXT NOT NULL,               -- e.g., "rahul7.jpg"
  storage_path TEXT NOT NULL,            -- e.g., "captures/rahul/rahul7.jpg"
  captured_at TIMESTAMPTZ DEFAULT NOW(),
  uploaded BOOLEAN DEFAULT FALSE
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_captures_person ON captures(person_name);
CREATE INDEX IF NOT EXISTS idx_captures_time ON captures(captured_at DESC);

-- Enable RLS
ALTER TABLE persons ENABLE ROW LEVEL SECURITY;
ALTER TABLE captures ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist (to avoid duplication errors)
DROP POLICY IF EXISTS "Allow upsert persons" ON persons;
DROP POLICY IF EXISTS "Allow anon select persons" ON persons;
DROP POLICY IF EXISTS "Allow insert from app" ON captures;
DROP POLICY IF EXISTS "Allow anon select captures" ON captures;

-- RLS Policies for persons table
-- Allow anon to do all actions (insert/update/select) for user signup and viewing
CREATE POLICY "Allow upsert persons" ON persons
  FOR ALL TO anon USING (true) WITH CHECK (true);

-- RLS Policies for captures table
-- Allow anon to insert new photo records
CREATE POLICY "Allow insert from app" ON captures
  FOR INSERT TO anon WITH CHECK (true);

-- Allow anon to select capture records to display in the gallery
CREATE POLICY "Allow anon select captures" ON captures
  FOR SELECT TO anon USING (true);


-- STORAGE BUCKET RULES (Setup via Storage -> Policies in dashboard)
-- Note: Make sure to create a private bucket named 'captures' first.
--
-- SQL to allow anon role to upload and view objects in 'captures' storage:
-- (Uncomment and run if configuring storage via SQL)
/*
-- 1. Enable INSERT for public uploads
CREATE POLICY "Allow public uploads" ON storage.objects
  FOR INSERT TO anon WITH CHECK (bucket_id = 'captures');

-- 2. Enable SELECT for viewing captured photos
CREATE POLICY "Allow public views" ON storage.objects
  FOR SELECT TO anon USING (bucket_id = 'captures');
*/
