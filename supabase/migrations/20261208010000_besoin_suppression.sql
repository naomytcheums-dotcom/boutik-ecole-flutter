-- Suppression réelle d'un besoin (retour du 07/12/2026) : seulement s'il n'a reçu AUCUNE proposition et n'a aucun contrat.
-- Sinon l'archivage existant (need_archive) reste la voie : les propositions des étudiants et l'historique sont conservés.
-- Mêmes droits que need_archive (_mission_client_gate « decide »). Renvoie les chemins des fichiers à retirer du stockage.
-- Additif. Retour arrière : drop function need_delete(uuid);

create or replace function need_delete(p_id uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; v_paths jsonb;
begin
  begin
    m := _mission_client_gate(p_id, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' or sqlerrm like 'Connexion%' then raise; end if;
    raise exception 'Besoin introuvable';
  end;
  perform 1 from missions where id = m.id for update;
  if m.status in ('assigned', 'in_progress', 'delivered', 'closed', 'completed') then
    raise exception 'Ce besoin a un contrat ou un historique : il ne peut pas être supprimé';
  end if;
  if exists (select 1 from mission_proposals where mission_id = m.id) then
    raise exception 'Des propositions ont été reçues : retirez le besoin, il restera dans vos archives';
  end if;
  select coalesce(jsonb_agg(path), '[]'::jsonb) into v_paths from need_media where mission_id = m.id and kind <> 'link';
  delete from missions where id = m.id;
  insert into audit_log (actor, action, target, category, level) values (auth.uid()::text, 'Besoin supprimé définitivement', coalesce(m.title, m.number), 'Entreprise', 'Info');
  return v_paths;
end $$;

revoke all on function need_delete(uuid) from public, anon;
grant execute on function need_delete(uuid) to authenticated;
