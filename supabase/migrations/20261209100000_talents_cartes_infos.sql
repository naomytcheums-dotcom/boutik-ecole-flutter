-- Additif : infos complémentaires pour les cartes de la recherche de talents (dernier diplôme, niveau, projets, qualifications, portfolio, CV).
-- Aucune table ni fonction existante n'est modifiée : talents_search reste telle quelle. Cette fonction est appelée avec les identifiants
-- déjà renvoyés par talents_search et ne répond que pour les profils visibles (_talent_listable) à un compte connecté, non suspendu,
-- dont l'organisation n'est pas bloquée. Le diplôme n'est exposé que s'il est vérifié ET que l'étudiant a activé le partage du titre.
create or replace function talent_cards_extra(p_ids uuid[]) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_class text;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  v_class := _viewer_class();
  if v_class in ('suspended', 'org_locked') then return '[]'::jsonb; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id,
      'level', coalesce(p.study_level, ''),
      'last_diploma', (select d.title from diploma_dossiers d
                        where d.owner_id = p.id and d.kind = 'diploma' and d.status = 'verified' and d.share_enabled and 'title' = any(d.share_fields)
                        order by coalesce(d.award_date, d.verified_at::date) desc nulls last limit 1),
      'last_diploma_year', (select extract(year from coalesce(d.award_date, d.verified_at::date))::int from diploma_dossiers d
                        where d.owner_id = p.id and d.kind = 'diploma' and d.status = 'verified' and d.share_enabled and 'title' = any(d.share_fields)
                        order by coalesce(d.award_date, d.verified_at::date) desc nulls last limit 1),
      'qualifications', (select count(*)::int from diploma_dossiers d
                        where d.owner_id = p.id and d.kind in ('certification', 'qualification', 'diploma') and d.status = 'verified' and d.share_enabled),
      'projects', (select count(*)::int from portfolio_items i where i.owner_id = p.id and i.kind = 'realisation'),
      'has_portfolio', exists (select 1 from portfolio_items i where i.owner_id = p.id),
      'has_cv', _cv_published(p.id)))
    from profiles p
    where p.id = any((select coalesce(array_agg(x), '{}') from (select unnest(coalesce(p_ids, '{}'::uuid[])) x limit 50) t))
      and _talent_listable(p.id)), '[]'::jsonb);
end $$;
revoke all on function talent_cards_extra(uuid[]) from public, anon;
grant execute on function talent_cards_extra(uuid[]) to authenticated;
