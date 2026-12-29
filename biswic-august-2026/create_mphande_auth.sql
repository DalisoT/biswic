-- create_mphande_auth.sql
-- Run this in Supabase SQL Editor to create Mphande's auth user directly.
-- The trigger will mirror it to public.User with the proper metadata.
-- =============================================================================

INSERT INTO auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at,
  confirmation_token,
  email_change,
  email_change_token_new,
  recovery_token
)
VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'mphande.george@biswic.local',
  crypt('Welcome@2026', gen_salt('bf')),
  NOW(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"service_number":"105734","full_name":"Mphande George","role":"MEMBER","phone":"+260971000001"}'::jsonb,
  NOW(),
  NOW(),
  '',
  '',
  '',
  ''
);
