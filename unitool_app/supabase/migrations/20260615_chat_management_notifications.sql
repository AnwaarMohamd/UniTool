-- 1. تطوير إدارة المحادثات (Mute/Delete)
alter table public.conversation_participants
  add column if not exists is_muted boolean default false,
  add column if not exists archived_at timestamptz; -- للمسح "الوهمي" من عند المستخدم

-- دالة لكتم/إلغاء كتم المحادثة
create or replace function public.toggle_conversation_mute(p_conversation_id uuid)
returns void as $$
begin
  update public.conversation_participants
  set is_muted = not is_muted
  where conversation_id = p_conversation_id and user_id = auth.uid();
end;
$$ language plpgsql security definer;

-- دالة "لمسح" المحادثة من قائمة المستخدم (أرشفة)
create or replace function public.archive_conversation(p_conversation_id uuid)
returns void as $$
begin
  update public.conversation_participants
  set archived_at = now()
  where conversation_id = p_conversation_id and user_id = auth.uid();
end;
$$ language plpgsql security definer;

-- 2. دالة المسح الفعلي للإشعارات
create or replace function public.delete_user_notifications()
returns void as $$
begin
  delete from public.notifications
  where user_id = auth.uid();
end;
$$ language plpgsql security definer;