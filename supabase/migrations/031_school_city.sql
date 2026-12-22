-- Migration 031 : ajouter la ville à l'école
alter table public.schools
  add column if not exists city text;
