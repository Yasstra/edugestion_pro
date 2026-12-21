-- Authenticated users may edit their contact details, but must not be able
-- to grant themselves an admin role or move their profile to another school.
-- Workspace creation updates school_id through the SECURITY DEFINER RPC.
revoke update on table public.profiles from authenticated;

grant update (first_name, last_name, phone, updated_at)
  on table public.profiles to authenticated;
