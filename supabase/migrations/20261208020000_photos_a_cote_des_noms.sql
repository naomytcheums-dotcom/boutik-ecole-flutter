-- Photos de profil à côté des noms : conversations, candidatures, équipe (retour du 07/12/2026).
-- Chaque fonction ne renvoie que les photos de personnes que l'appelant voit déjà nommément à cet endroit.
-- Additif. Retour arrière : drop function conversation_avatars(), opp_applicant_avatars(uuid), company_team_avatars(uuid);

create or replace function conversation_avatars() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_object_agg(p.conversation_id, pr.avatar_url), '{}'::jsonb)
  from conversation_participants p
  join conversation_participants q on q.conversation_id = p.conversation_id and q.user_id <> p.user_id
  join profiles pr on pr.id = q.user_id
  where p.user_id = auth.uid() and coalesce(pr.avatar_url, '') <> ''
$$;

create or replace function opp_applicant_avatars(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not exists (select 1 from opportunities where id = p_id and _opp_can(poster_id, false)) then raise exception 'Offre introuvable'; end if;
  return coalesce((select jsonb_object_agg(pr.id, pr.avatar_url) from opportunity_applications a join profiles pr on pr.id = a.applicant_id
                    where a.opportunity_id = p_id and coalesce(pr.avatar_url, '') <> ''), '{}'::jsonb);
end $$;

create or replace function company_team_avatars(p_owner uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_owner uuid;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  v_owner := company_effective_owner(p_owner);
  if company_role_of(v_owner) is null then raise exception 'Réservé à l''équipe de l''organisation'; end if;
  return coalesce((select jsonb_object_agg(pr.id, pr.avatar_url) from profiles pr
                    where coalesce(pr.avatar_url, '') <> ''
                      and (pr.id = v_owner or exists (select 1 from company_members m where m.owner_id = v_owner and m.user_id = pr.id and m.status = 'active'))), '{}'::jsonb);
end $$;

revoke all on function conversation_avatars(), opp_applicant_avatars(uuid), company_team_avatars(uuid) from public, anon;
grant execute on function conversation_avatars(), opp_applicant_avatars(uuid), company_team_avatars(uuid) to authenticated;
