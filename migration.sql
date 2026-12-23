begin;
-- These prefixed tables are independent of existing applications. No money,
-- account sales, delivery, private messaging, or virtual item transfers.
create table public.lootora_games (
  id text primary key check (id ~ '^[a-z]+$'),
  name text not null, platform text not null check(platform in ('Roblox','Supercell')),
  official_url text not null check(official_url ~ '^https://(www\.roblox\.com/games/|supercell\.com/)'),
  artwork integer not null check(artwork between 0 and 6),
  verified_on date not null default current_date
);
create table public.lootora_moderators (
  user_id uuid primary key references auth.users(id) on delete cascade
);
create table public.lootora_posts (
  id uuid primary key default gen_random_uuid(),
  author uuid not null default auth.uid() references auth.users(id) on delete cascade,
  game_id text not null references public.lootora_games(id),
  title text not null check(char_length(trim(title)) between 3 and 70),
  description text not null check(char_length(trim(description)) between 12 and 400),
  category text not null check(category in ('Collection','Achievement','Item guide')),
  status text not null default 'pending' check(status in ('pending','approved','rejected','hidden')),
  created_at timestamptz not null default now(),
  check (title !~* '(https?://|www\.|@|discord|paypal|cashapp|robux|\$|sell|buy|trade|account|password)' and description !~* '(https?://|www\.|@|discord|paypal|cashapp|robux|\$|sell|buy|trade|account|password)')
);
create table public.lootora_saved (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  post_id uuid references public.lootora_posts(id) on delete cascade,
  primary key(user_id,post_id)
);
create table public.lootora_messages (
  id uuid primary key default gen_random_uuid(),
  author uuid not null default auth.uid() references auth.users(id) on delete cascade,
  post_id uuid not null references public.lootora_posts(id) on delete cascade,
  message text not null check(message in ('Great collection!','Thanks for sharing!','Helpful guide!','Congratulations!')),
  created_at timestamptz not null default now(),
  unique(author,post_id,message)
);
create table public.lootora_reports (
  id uuid primary key default gen_random_uuid(),
  reporter uuid not null default auth.uid() references auth.users(id) on delete cascade,
  post_id uuid not null references public.lootora_posts(id) on delete cascade,
  reason text not null check(reason in ('Prohibited transaction','Personal information','Incorrect information','Inappropriate content')),
  status text not null default 'open' check(status in ('open','resolved')),
  created_at timestamptz not null default now(),
  unique(reporter,post_id,reason)
);
create index lootora_posts_public_idx on public.lootora_posts(status,game_id,created_at desc);
create index lootora_posts_author_idx on public.lootora_posts(author);
create index lootora_messages_post_idx on public.lootora_messages(post_id,created_at);
create index lootora_reports_status_idx on public.lootora_reports(status,created_at);
alter table public.lootora_games enable row level security;
alter table public.lootora_moderators enable row level security;
alter table public.lootora_posts enable row level security;
alter table public.lootora_saved enable row level security;
alter table public.lootora_messages enable row level security;
alter table public.lootora_reports enable row level security;
revoke all on public.lootora_games,public.lootora_moderators,public.lootora_posts,public.lootora_saved,public.lootora_messages,public.lootora_reports from anon,authenticated;
grant select on public.lootora_games,public.lootora_posts,public.lootora_messages to anon,authenticated;
grant select on public.lootora_moderators,public.lootora_saved,public.lootora_reports to authenticated;
grant insert(game_id,title,description,category) on public.lootora_posts to authenticated;
grant update(status,title,description,category,game_id) on public.lootora_posts to authenticated;
grant delete on public.lootora_posts to authenticated;
grant insert(post_id) on public.lootora_saved to authenticated;
grant delete on public.lootora_saved to authenticated;
grant insert(post_id,message) on public.lootora_messages to authenticated;
grant delete on public.lootora_messages to authenticated;
grant insert(post_id,reason) on public.lootora_reports to authenticated;
grant update(status) on public.lootora_reports to authenticated;
create policy lootora_games_read on public.lootora_games for select to anon,authenticated using(true);
create policy lootora_mod_own on public.lootora_moderators for select to authenticated using(user_id=(select auth.uid()));
create policy lootora_post_public on public.lootora_posts for select to anon,authenticated using(status='approved');
create policy lootora_post_own on public.lootora_posts for select to authenticated using(author=(select auth.uid()) or exists(select 1 from public.lootora_moderators where user_id=(select auth.uid())));
create policy lootora_post_create on public.lootora_posts for insert to authenticated with check(author=(select auth.uid()) and status='pending');
create policy lootora_post_edit on public.lootora_posts for update to authenticated using(author=(select auth.uid()) and status in ('pending','rejected')) with check(author=(select auth.uid()) and status='pending');
create policy lootora_post_moderate on public.lootora_posts for update to authenticated using(exists(select 1 from public.lootora_moderators where user_id=(select auth.uid()))) with check(exists(select 1 from public.lootora_moderators where user_id=(select auth.uid())));
create policy lootora_post_remove on public.lootora_posts for delete to authenticated using(author=(select auth.uid()));
create policy lootora_saved_read on public.lootora_saved for select to authenticated using(user_id=(select auth.uid()));
create policy lootora_saved_add on public.lootora_saved for insert to authenticated with check(user_id=(select auth.uid()) and exists(select 1 from public.lootora_posts p where p.id=post_id and p.status='approved'));
create policy lootora_saved_remove on public.lootora_saved for delete to authenticated using(user_id=(select auth.uid()));
create policy lootora_message_read on public.lootora_messages for select to anon,authenticated using(exists(select 1 from public.lootora_posts p where p.id=post_id and p.status='approved'));
create policy lootora_message_add on public.lootora_messages for insert to authenticated with check(author=(select auth.uid()) and exists(select 1 from public.lootora_posts p where p.id=post_id and p.status='approved'));
create policy lootora_message_remove on public.lootora_messages for delete to authenticated using(author=(select auth.uid()) or exists(select 1 from public.lootora_moderators where user_id=(select auth.uid())));
create policy lootora_report_read on public.lootora_reports for select to authenticated using(reporter=(select auth.uid()) or exists(select 1 from public.lootora_moderators where user_id=(select auth.uid())));
create policy lootora_report_add on public.lootora_reports for insert to authenticated with check(reporter=(select auth.uid()) and status='open' and exists(select 1 from public.lootora_posts p where p.id=post_id and p.status='approved'));
create policy lootora_report_resolve on public.lootora_reports for update to authenticated using(exists(select 1 from public.lootora_moderators where user_id=(select auth.uid()))) with check(exists(select 1 from public.lootora_moderators where user_id=(select auth.uid())));
insert into public.lootora_games(id,name,platform,official_url,artwork,verified_on) values
 ('adopt','Adopt Me!','Roblox','https://www.roblox.com/games/920587237/Adopt-Me',0,'2026-12-23'),
 ('garden','Grow a Garden','Roblox','https://www.roblox.com/games/126884695634066/Grow-a-Garden',1,'2026-12-23'),
 ('brainrot','Steal a Brainrot','Roblox','https://www.roblox.com/games/109983668079237/Steal-a-Brainrot',2,'2026-12-23'),
 ('blox','Blox Fruits','Roblox','https://www.roblox.com/games/2753915549/Blox-Fruits',3,'2026-12-23'),
 ('mystery','Murder Mystery 2','Roblox','https://www.roblox.com/games/142823291/Murder-Mystery-2',4,'2026-12-23'),
 ('pet','Pet Simulator 99','Roblox','https://www.roblox.com/games/8737899170/Pet-Simulator-99',6,'2026-12-23'),
 ('brawl','Brawl Stars','Supercell','https://supercell.com/brawlstars/en/',5,'2026-12-23'),
 ('fisch','Fisch','Roblox','https://www.roblox.com/games/16732694052/Fisch',3,'2026-12-23'),
 ('bee','Bee Swarm Simulator','Roblox','https://www.roblox.com/games/1537690962/Bee-Swarm-Simulator',1,'2026-12-23'),
 ('brook','Brookhaven RP','Roblox','https://www.roblox.com/games/4924922222/Brookhaven-RP',0,'2026-12-23');
alter publication supabase_realtime add table public.lootora_posts,public.lootora_messages;
-- Isolated Lootora membership, owners, community recognition balances and audit.
create schema lootora_internal;
revoke all on schema lootora_internal from public;
grant usage on schema lootora_internal to authenticated;
create table public.lootora_members (
 user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
 joined_at timestamptz not null default now()
);
create table public.lootora_owners (
 user_id uuid primary key references public.lootora_members(user_id) on delete cascade
);
create table public.lootora_wallets (
 user_id uuid primary key references public.lootora_members(user_id) on delete cascade,
 balance integer not null default 0 check(balance between 0 and 1000000)
);
create table public.lootora_credit_ledger (
 id bigint generated always as identity primary key,
 user_id uuid not null references public.lootora_members(user_id) on delete cascade,
 actor uuid references auth.users(id) on delete set null,
 delta integer not null check(delta between -1000 and 1000 and delta<>0),
 balance_after integer not null check(balance_after between 0 and 1000000),
 reason text not null check(reason in ('Community contribution','Recognition','Correction')),
 created_at timestamptz not null default now()
);
create table public.lootora_audit (
 id bigint generated always as identity primary key,
 actor uuid references auth.users(id) on delete set null,
 action text not null,
 target text not null,
 details jsonb not null default '{}',
 created_at timestamptz not null default now()
);
create index lootora_ledger_user_time on public.lootora_credit_ledger(user_id,created_at desc);
create index lootora_audit_time on public.lootora_audit(created_at desc);
alter table public.lootora_members enable row level security;
alter table public.lootora_owners enable row level security;
alter table public.lootora_wallets enable row level security;
alter table public.lootora_credit_ledger enable row level security;
alter table public.lootora_audit enable row level security;
revoke all on public.lootora_members,public.lootora_owners,public.lootora_wallets,public.lootora_credit_ledger,public.lootora_audit from public,anon,authenticated;
grant select on public.lootora_members,public.lootora_owners,public.lootora_wallets,public.lootora_credit_ledger,public.lootora_audit to authenticated;
grant insert(user_id) on public.lootora_members to authenticated;
create policy lootora_owner_self on public.lootora_owners for select to authenticated using(user_id=(select auth.uid()));
create policy lootora_members_own on public.lootora_members for select to authenticated using(user_id=(select auth.uid()) or exists(select 1 from public.lootora_owners o where o.user_id=(select auth.uid())));
create policy lootora_members_join on public.lootora_members for insert to authenticated with check(user_id=(select auth.uid()));
create policy lootora_wallet_read on public.lootora_wallets for select to authenticated using(user_id=(select auth.uid()) or exists(select 1 from public.lootora_owners o where o.user_id=(select auth.uid())));
create policy lootora_ledger_read on public.lootora_credit_ledger for select to authenticated using(user_id=(select auth.uid()) or exists(select 1 from public.lootora_owners o where o.user_id=(select auth.uid())));
create policy lootora_audit_read on public.lootora_audit for select to authenticated using(exists(select 1 from public.lootora_owners o where o.user_id=(select auth.uid())));
-- Only the internal procedure may modify wallets or append to the ledger.
-- The public invoker delegates to an explicitly checked, non-exposed procedure.
create function lootora_internal.adjust(p_user uuid,p_delta integer,p_reason text) returns integer
language plpgsql security definer set search_path='' as $$
declare v_actor uuid := auth.uid(); v_balance integer;
begin
 if v_actor is null or not exists(select 1 from public.lootora_owners where user_id=v_actor) then
  raise exception 'Owner permission required' using errcode='42501';
 end if;
 if p_delta is null or p_delta=0 or p_delta < -1000 or p_delta > 1000 or p_reason is null or p_reason not in ('Community contribution','Recognition','Correction') then
  raise exception 'Invalid recognition adjustment' using errcode='22023';
 end if;
 if not exists(select 1 from public.lootora_members where user_id=p_user) then
  raise exception 'Not a Lootora member' using errcode='22023';
 end if;
 insert into public.lootora_wallets(user_id,balance) values(p_user,0) on conflict(user_id) do nothing;
 select balance into v_balance from public.lootora_wallets where user_id=p_user for update;
 if v_balance+p_delta < 0 or v_balance+p_delta > 1000000 then
  raise exception 'Recognition balance out of range' using errcode='22023';
 end if;
 v_balance:=v_balance+p_delta;
 update public.lootora_wallets set balance=v_balance where user_id=p_user;
 insert into public.lootora_credit_ledger(user_id,actor,delta,balance_after,reason)
 values(p_user,v_actor,p_delta,v_balance,p_reason);
 insert into public.lootora_audit(actor,action,target,details)
 values(v_actor,'recognition_adjustment',p_user::text,jsonb_build_object('delta',p_delta,'balance_after',v_balance,'reason',p_reason));
 return v_balance;
end; $$;
revoke all on function lootora_internal.adjust(uuid,integer,text) from public,anon,authenticated;
grant execute on function lootora_internal.adjust(uuid,integer,text) to authenticated;
create function public.lootora_adjust_credits(p_user uuid,p_delta integer,p_reason text) returns integer
language sql security invoker set search_path='' as $$ select lootora_internal.adjust(p_user,p_delta,p_reason) $$;
revoke all on function public.lootora_adjust_credits(uuid,integer,text) from public,anon,authenticated;
grant execute on function public.lootora_adjust_credits(uuid,integer,text) to authenticated;
-- Auditable post/report status changes, no client insert rights.
create function lootora_internal.log_moderation() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if old.status is distinct from new.status then
 insert into public.lootora_audit(actor,action,target,details)
 values(auth.uid(),TG_TABLE_NAME||'_status',new.id::text,jsonb_build_object('from',old.status,'to',new.status));
 end if;
 return new;
end; $$;
revoke all on function lootora_internal.log_moderation() from public,anon,authenticated;
create trigger lootora_post_audit after update of status on public.lootora_posts for each row execute function lootora_internal.log_moderation();
create trigger lootora_report_audit after update of status on public.lootora_reports for each row execute function lootora_internal.log_moderation();
-- Apply member-only restrictions without changing existing PixelFlow policies.
create policy lootora_posts_member_required on public.lootora_posts as restrictive for insert to authenticated with check(exists(select 1 from public.lootora_members where user_id=(select auth.uid())));
create policy lootora_messages_member_required on public.lootora_messages as restrictive for insert to authenticated with check(exists(select 1 from public.lootora_members where user_id=(select auth.uid())));
create policy lootora_saved_member_required on public.lootora_saved as restrictive for insert to authenticated with check(exists(select 1 from public.lootora_members where user_id=(select auth.uid())));
create policy lootora_reports_member_required on public.lootora_reports as restrictive for insert to authenticated with check(exists(select 1 from public.lootora_members where user_id=(select auth.uid())));

commit;
