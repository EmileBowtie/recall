create table if not exists public.recall_ai_usage (user_id uuid not null, day date not null, used integer not null default 0, primary key(user_id,day));
alter table public.recall_ai_usage enable row level security;
revoke all on public.recall_ai_usage from anon, authenticated;
create or replace function public.recall_claim_ai_quota() returns boolean language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid(); d date := (now() at time zone 'UTC')::date; n integer;
begin
if uid is null then return false; end if;
perform pg_catalog.pg_advisory_xact_lock(719281);
if (select coalesce(sum(used),0) from public.recall_ai_usage where day=d)>=30 then return false; end if;
insert into public.recall_ai_usage(user_id,day,used) values(uid,d,1)
on conflict(user_id,day) do update set used=public.recall_ai_usage.used+1 where public.recall_ai_usage.used<3 returning used into n;
return n is not null;
end; $$;
revoke all on function public.recall_claim_ai_quota() from public, anon;
grant execute on function public.recall_claim_ai_quota() to authenticated;