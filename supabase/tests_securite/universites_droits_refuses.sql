begin;
-- Correctif de sécurité (additif) : un compte sans rôle dans l'université passait les contrôles « rôle parmi (...) » car NULL NOT IN (...) ne refuse pas.
-- On remplace les fonctions concernées par une version qui refuse explicitement quand le rôle est absent.

create or replace function _inst_has(p_inst uuid, p_roles text[]) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(_inst_role(p_inst) = any (p_roles), false)
$$;
revoke all on function _inst_has(uuid, text[]) from public, anon;

create or replace function inst_update(p_inst uuid, p jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _inst_has(p_inst, array['admin', 'head']) then raise exception 'Modification réservée aux responsables de l''université'; end if;
  update institutions set
    description = left(coalesce(p->>'description', description), 4000),
    address = left(coalesce(p->>'address', address), 300),
    website = left(coalesce(p->>'website', website), 300),
    contact_email = left(coalesce(p->>'contact_email', contact_email), 200),
    contact_phone = left(coalesce(p->>'contact_phone', contact_phone), 60),
    logo_path = case when p ? 'logo_path' then nullif(p->>'logo_path', '') else logo_path end
  where id = p_inst;
  perform _inst_log(p_inst, 'informations_modifiees', p_inst::text, p - 'logo_path');
end $$;

create or replace function inst_public_set(p_inst uuid, p_public boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _inst_has(p_inst, array['admin', 'head']) then raise exception 'Réservé aux responsables de l''université'; end if;
  update institutions set public_page = p_public where id = p_inst and account_status = 'verified';
  perform _inst_log(p_inst, case when p_public then 'page_publique_activee' else 'page_publique_masquee' end, p_inst::text);
end $$;

create or replace function inst_department_add(p_inst uuid, p_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not _inst_has(p_inst, array['admin', 'head', 'manager']) then raise exception 'Réservé aux gestionnaires de l''université'; end if;
  if char_length(trim(coalesce(p_name, ''))) < 2 then raise exception 'Nom du département requis'; end if;
  insert into departments (institution_id, name, status, proposed_by, reviewed_by, reviewed_at) values (p_inst, trim(p_name), 'verified', auth.uid(), auth.uid(), now())
  on conflict do nothing returning id into v;
  perform _inst_log(p_inst, 'departement_ajoute', coalesce(v::text, ''), jsonb_build_object('name', p_name));
  return v;
end $$;

create or replace function inst_partnership_propose(p_inst uuid, p_partner uuid, p_partner_name text, p_kind text, p_note text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; v_name text := trim(coalesce(p_partner_name, ''));
begin
  if not _inst_has(p_inst, array['admin', 'head']) then raise exception 'Réservé aux responsables de l''université'; end if;
  if p_partner is not null then
    select name into v_name from institutions where id = p_partner and account_status = 'verified';
    if v_name is null then raise exception 'Université partenaire introuvable ou non vérifiée'; end if;
  end if;
  if char_length(coalesce(v_name, '')) < 3 then raise exception 'Nom du partenaire requis'; end if;
  insert into inst_partnerships (institution_id, partner_institution_id, partner_name, kind, note, proposed_by) values (p_inst, p_partner, v_name, coalesce(nullif(p_kind, ''), 'collaboration'), left(coalesce(p_note, ''), 1000), auth.uid()) returning id into v;
  perform _inst_log(p_inst, 'partenariat_propose', v::text, jsonb_build_object('partner', v_name));
  return v;
end $$;

create or replace function inst_partnership_decide(p_id uuid, p_decision text) returns void
language plpgsql security definer set search_path = public as $$
declare pa inst_partnerships; allowed boolean;
begin
  select * into pa from inst_partnerships where id = p_id for update;
  if not found then raise exception 'Partenariat introuvable'; end if;
  if p_decision not in ('accept', 'decline', 'end') then raise exception 'Décision inconnue'; end if;
  allowed := case
    when p_decision = 'end' then _inst_has(pa.institution_id, array['admin', 'head'])
    when pa.partner_institution_id is not null then _inst_has(pa.partner_institution_id, array['admin', 'head'])
    else coalesce(is_admin_team_member(), false) end;
  if not coalesce(allowed, false) then raise exception 'Décision non autorisée'; end if;
  update inst_partnerships set status = case p_decision when 'accept' then 'active' when 'decline' then 'declined' else 'ended' end, decided_by = auth.uid(), decided_at = now() where id = p_id;
  perform _inst_log(pa.institution_id, 'partenariat_' || p_decision, p_id::text);
end $$;

do $$
declare u1 uuid; u2 uuid; inst uuid := '11111111-1111-1111-1111-111111111111'; res text := '';
begin
  select id into u1 from profiles where role::text not in ('admin','dept','direction') and not coalesce(suspended,false) order by created_at limit 1;
  insert into institutions (id, name, kind, status, level, account_status) values ('11111111-1111-1111-1111-111111111111', 'Université Sécurité Test', 'autre', 'verified', 'universite', 'verified');
  insert into inst_partnerships (id, institution_id, partner_name) values ('22222222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', 'Partenaire Test');
  perform set_config('request.jwt.claims', json_build_object('sub', u1, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin perform inst_update(inst, '{"description":"piratage"}'::jsonb); res := res || 'UPDATE: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'update refusé: ' || sqlerrm || E'
'; end;
  begin perform inst_public_set(inst, true); res := res || 'PUBLIC SET: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'activation page refusée: ' || sqlerrm || E'
'; end;
  begin perform inst_department_add(inst, 'Faux département'); res := res || 'DEPT ADD: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'ajout département refusé: ' || sqlerrm || E'
'; end;
  begin perform inst_partnership_propose(inst, null, 'Faux partenaire', 'collaboration', ''); res := res || 'PROPOSE: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'proposition refusée: ' || sqlerrm || E'
'; end;
  begin perform inst_partnership_decide('22222222-2222-2222-2222-222222222222', 'accept'); res := res || 'ACCEPT: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'acceptation refusée: ' || sqlerrm || E'
'; end;
  begin perform inst_member_set(inst, u1, 'admin', null, true); res := res || 'AUTO-ADMIN: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'auto-nomination refusée: ' || sqlerrm || E'
'; end;
  begin perform inst_post_save(inst, null, '{"title":"Faux communiqué"}'::jsonb, true); res := res || 'POST: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'publication refusée: ' || sqlerrm || E'
'; end;
  begin perform inst_audit_list(inst); res := res || 'JOURNAL: PERMIS (ECHEC)' || E'
'; exception when others then res := res || 'journal refusé: ' || sqlerrm || E'
'; end;
  res := res || 'page publique (non activée): ' || coalesce(inst_public_get(inst)::text, 'null') || E'
';
  raise exception E'RAPPORT
%', res;
end $$;
rollback;
