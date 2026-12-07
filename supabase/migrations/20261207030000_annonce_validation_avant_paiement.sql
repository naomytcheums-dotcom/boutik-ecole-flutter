-- Annonce avec récompense : l'équipe valide AVANT que l'organisateur paie (retour du 07/12/2026).
-- Avant : paiement puis validation. Après : validation, puis paiement, puis publication automatique.
-- Additif : une colonne, quatre fonctions redéfinies. La règle « jamais publiée sans la somme en séquestre » (ann_prize_gate) reste inchangée.
-- Les récompenses déjà en séquestre se valident comme avant.
-- Retour arrière : recréer ann_decide (20261114001400), ann_prize_set, ann_prize_checkout, on_prize_paid et _ann_card (20261114004000) ;
--   alter table contest_announcements drop column approved_at;

alter table contest_announcements add column if not exists approved_at timestamptz;

create or replace function ann_decide(p_id uuid, p_approve boolean, p_verified boolean default false, p_note text default '') returns text
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype;
begin
  if coalesce(current_role_name()::text, '') not in ('admin', 'dept') then raise exception 'Réservé à l''équipe de la plateforme'; end if;
  select * into a from contest_announcements where id = p_id for update;
  if not found then raise exception 'Annonce introuvable'; end if;
  if not p_approve and char_length(btrim(coalesce(p_note, ''))) < 3 then raise exception 'Indiquez le motif du refus'; end if;
  if p_approve and a.prize_amount > 0 and a.prize_status = 'awaiting' then
    update contest_announcements set status = 'pending', approved_at = now(), verified = coalesce(p_verified, false),
      review_note = nullif(left(btrim(coalesce(p_note, '')), 500), '') where id = p_id;
    perform notify_user(a.poster_id, 'contest_review', 'Annonce validée : paiement attendu',
      '« ' || a.title || ' » est validée. Payez la récompense de ' || a.prize_amount || ' FCFA dans « Mes annonces » pour la publier.', jsonb_build_object('announcement', p_id));
    return 'approved';
  end if;
  update contest_announcements set status = case when p_approve then 'published' else 'rejected' end, verified = case when p_approve then coalesce(p_verified, false) else false end,
    approved_at = case when p_approve then now() else null end, review_note = nullif(left(btrim(coalesce(p_note, '')), 500), '') where id = p_id;
  perform notify_user(a.poster_id, 'contest_review', case when p_approve then 'Annonce publiée' else 'Annonce refusée' end,
    case when p_approve then '« ' || a.title || ' » est visible des étudiants.' else '« ' || a.title || ' » n''a pas été validée : ' || left(btrim(p_note), 300) end, jsonb_build_object('announcement', p_id));
  return case when p_approve then 'published' else 'rejected' end;
end $$;

-- Changer le montant annule la validation : l'équipe relit.
create or replace function ann_prize_set(p_ann uuid, p_amount integer) returns text
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; r record;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into a from contest_announcements where id = p_ann and poster_id = auth.uid() for update;
  if not found then raise exception 'Annonce introuvable'; end if;
  if a.status not in ('pending', 'rejected') then raise exception 'La récompense se fixe avant la publication'; end if;
  if a.prize_status in ('held', 'awarded') then raise exception 'La récompense est déjà sous séquestre'; end if;
  if p_amount is null or p_amount < 0 or p_amount > 100000000 then raise exception 'Montant invalide'; end if;
  if p_amount > 0 and p_amount < 1000 then raise exception 'La récompense est d''au moins 1 000 FCFA'; end if;
  update contest_announcements set prize_amount = p_amount, prize_status = case when p_amount > 0 then 'awaiting' else 'none' end,
    approved_at = case when p_amount = a.prize_amount then approved_at else null end where id = p_ann;
  if a.approved_at is not null and p_amount <> a.prize_amount then
    for r in select id from profiles where role::text = 'admin' loop
      perform notify_user(r.id, 'contest_review', 'Concours à revalider', 'La récompense de « ' || a.title || ' » a changé.', jsonb_build_object('announcement', p_ann));
    end loop;
  end if;
  return case when p_amount > 0 then 'awaiting' else 'none' end;
end $$;

create or replace function ann_prize_checkout(p_ann uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; v_id uuid; v_ref text;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into a from contest_announcements where id = p_ann and poster_id = auth.uid();
  if not found then raise exception 'Annonce introuvable'; end if;
  if a.prize_status <> 'awaiting' or a.prize_amount <= 0 then raise exception 'Aucune récompense à payer pour cette annonce'; end if;
  if a.status <> 'pending' or a.approved_at is null then raise exception 'L''équipe doit d''abord valider l''annonce : le paiement sera demandé ensuite'; end if;
  v_id := payment_start('event', 'prize:' || a.id, a.prize_amount, 'tara');
  select reference into v_ref from payment_transactions where id = v_id;
  return jsonb_build_object('id', v_id, 'reference', v_ref, 'amount', a.prize_amount, 'title', a.title);
end $$;

create or replace function on_prize_paid() returns trigger
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; v_entry uuid; v_publier boolean;
begin
  if new.status = 'confirmed' and old.status is distinct from 'confirmed' and new.kind = 'event' and new.subject like 'prize:%' then
    select * into a from contest_announcements where id::text = substr(new.subject, 7) for update;
    if found and a.prize_status = 'awaiting' and a.poster_id = new.payer_id and new.amount >= a.prize_amount then
      insert into money_entries (kind, ref, payer_id, beneficiary_id, gross, platform_amount, split, status)
      values ('event', new.reference, new.payer_id, null, new.amount, new.amount, 'séquestre défi', 'held') returning id into v_entry;
      v_publier := a.status = 'pending' and a.approved_at is not null;
      update contest_announcements set prize_status = 'held', prize_entry = v_entry, status = case when v_publier then 'published' else status end where id = a.id;
      insert into notifications (user_id, kind, title, body, data)
        values (a.poster_id, 'contest_prize', 'Récompense sous séquestre', a.prize_amount || ' FCFA sont conservés par Boutik-École pour « ' || a.title || ' ». '
          || case when v_publier then 'L''annonce est maintenant publiée.' else 'L''annonce peut maintenant être validée.' end, jsonb_build_object('announcement', a.id));
    end if;
  end if;
  return null;
end $$;

create or replace function _ann_card(a contest_announcements, p_user uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', a.id, 'title', a.title, 'organizer', a.organizer, 'organizer_kind', a.organizer_kind, 'country', a.country, 'place_kind', a.place_kind, 'place', a.place, 'domain', a.domain, 'kind', a.kind,
    'deadline', a.deadline, 'reward', a.reward, 'eligible_level', a.eligible_level, 'eligible_age', a.eligible_age, 'eligible_department', a.eligible_department, 'eligible_country', a.eligible_country, 'iut_only', a.iut_only,
    'free', a.free, 'cost_amount', a.cost_amount, 'cost_currency', a.cost_currency, 'verified', a.verified, 'status', a.status, 'created_at', a.created_at,
    'prize_amount', a.prize_amount, 'prize_status', a.prize_status, 'approved', a.approved_at is not null,
    'prize_winner_name', case when a.prize_status = 'awarded' then display_name(a.prize_winner) else null end,
    'popular', (select count(*) from contest_ann_saves s where s.announcement_id = a.id) >= 5 or a.views >= 100,
    'saved', exists (select 1 from contest_ann_saves s where s.announcement_id = a.id and s.user_id = p_user))
$$;
revoke all on function _ann_card(contest_announcements, uuid) from public, anon, authenticated;
