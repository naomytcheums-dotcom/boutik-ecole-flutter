-- CORRECTIF DE SÉCURITÉ. 20261207030000 avait recréé ann_decide en écrasant l'enveloppe posée par H13 : un responsable de département pouvait
-- alors valider ou refuser l'annonce d'un autre département, et la décision n'était plus inscrite au journal d'audit.
-- On rétablit l'enveloppe (journal) et le contrôle de département, en gardant le comportement « validation puis paiement ».
-- Rappelle aussi aux seuls membres autorisés les nouvelles demandes de mentor (recipients écrasés par 20261202000000).
-- Aucune donnée modifiée. Retour arrière : sans objet (revenir en arrière rouvrirait la faille).

create or replace function _au_ann_decide(p_id uuid, p_approve boolean, p_verified boolean default false, p_note text default '') returns text
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype;
begin
  if coalesce(current_role_name()::text, '') not in ('admin', 'dept') then raise exception 'Réservé à l''équipe de la plateforme'; end if;
  select * into a from contest_announcements where id = p_id for update;
  if not found then raise exception 'Annonce introuvable'; end if;
  if not _dept_visible(a.poster_id) then raise exception 'Cette annonce ne relève pas de votre département : seule l''administration peut la décider'; end if;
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
revoke all on function _au_ann_decide(uuid, boolean, boolean, text) from public, anon, authenticated;

create or replace function ann_decide(p_id uuid, p_approve boolean, p_verified boolean default false, p_note text default '') returns text
language plpgsql security definer set search_path = public as $function$declare v_r text; begin /*h13:audit*/ v_r := _au_ann_decide($1, $2, $3, $4); perform _h13_audit('Annonce de concours décidée', 'id=' || coalesce($1::text, '') || ', ' || 'approve=' || coalesce($2::text, '') || ', ' || 'verified=' || coalesce($3::text, ''), 'Modération'); return v_r; end$function$;

do $patch$
declare v_def text;
begin
  select replace(pg_get_functiondef(p.oid), E'\r\n', E'\n') into v_def from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'mentor_save';
  if position('_team_recipients' in v_def) > 0 then return; end if;
  if position($m$role::text in ('admin', 'support') and not coalesce(suspended, false)$m$ in v_def) = 0 then raise exception 'correctif : motif introuvable dans mentor_save'; end if;
  execute replace(v_def, $m$role::text in ('admin', 'support') and not coalesce(suspended, false)$m$, $m$id in (select * from _team_recipients(array['support.requests'])) and not coalesce(suspended, false)$m$);
end $patch$;
