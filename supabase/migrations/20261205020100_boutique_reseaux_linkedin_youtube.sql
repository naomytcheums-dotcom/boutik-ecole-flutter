-- Boutiques : LinkedIn et YouTube acceptés parmi les réseaux. « website » reste accepté pour les valeurs déjà enregistrées.
create or replace function _shop_social_ok(p_key text, p_val text) returns boolean
language sql immutable as $$
  select p_key in ('instagram', 'facebook', 'whatsapp', 'tiktok', 'linkedin', 'youtube', 'website')
    and char_length(coalesce(p_val, '')) between 1 and 200
    and (p_val ~* '^https://[a-z0-9][a-z0-9.-]*\.[a-z]{2,}(/[^[:space:]]*)?$'
         or (p_key = 'whatsapp' and p_val ~ '^\+?[0-9 ]{8,16}$'))
$$;
revoke all on function _shop_social_ok(text, text) from public, anon, authenticated;
