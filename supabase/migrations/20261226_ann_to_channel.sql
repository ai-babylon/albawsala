-- إعلان المالك بالتطبيق ينزل مباشرة بقناة @IT_AI_AB ونسخة بكروب الطلاب (الدالة csync، action = app_ann)
-- أي خطأ هنا ما يوقف نشر الإعلان نفسه
create or replace function public.ann_to_channel() returns trigger
language plpgsql security definer set search_path to 'public' as $$
begin
  if new.source is null and new.status = 'approved'
     and exists (select 1 from admins o where o.role = 'owner' and lower(new.created_by) in (lower(o.username), o.tg_id::text)) then
    perform net.http_post(url := 'https://htkuiwkklrzgopyycary.supabase.co/functions/v1/csync',
      headers := '{"Content-Type":"application/json"}'::jsonb,
      body := jsonb_build_object('action', 'app_ann', 'id', new.id, 'secret', (select value from settings where key = 'sync_secret')),
      timeout_milliseconds := 30000);
  end if;
  return null;
exception when others then
  raise warning 'ann_to_channel: %', sqlerrm;
  return null;
end $$;
revoke all on function public.ann_to_channel() from public, anon, authenticated;
drop trigger if exists ann_to_channel_t on public.announcements;
create trigger ann_to_channel_t after insert or update of title, body, status, subject_id on public.announcements
  for each row execute function public.ann_to_channel();
