-- H14b · Lot COMPTE (2/2) : canaux de notification par défaut (demande du propriétaire F-040/F-041).
-- L'application (push) était déjà active par défaut (appareil abonné) ; WhatsApp ne l'était pas. Désormais, sans réglage enregistré, les notifications IMPORTANTES
-- (commandes, paiements, argent, litiges, vérification, sécurité…, liste `important` d'origine) partent aussi par WhatsApp — mais seulement vers le numéro de téléphone VÉRIFIÉ du compte
-- (règle G5 inchangée : un numéro non vérifié ne reçoit rien) et dans le plafond de 5 messages par 24 h (hors sécurité, argent, retraits). Un réglage explicite de la personne
-- (canal désactivé pour tout, ou pour un type) l'emporte toujours. SMS et e-mail restent sur consentement explicite. Aucune règle de facturation n'est touchée.
-- Seule la ligne « ok := … » du canal WhatsApp change par rapport à 20261119050000 ; le reste de la fonction est identique.
-- Retour arrière : recréer enqueue_notification depuis 20261119050000.
create or replace function enqueue_notification() returns trigger
language plpgsql security definer set search_path = public as $$
declare ch text; ok boolean; v_explicit boolean; v_star boolean; pr profiles%rowtype; addr text; wa text; v_phone text; v_cap integer;
  important boolean := new.kind in ('order', 'payment', 'claim', 'dispute', 'quote', 'money', 'mission', 'listing', 'support',
    'opportunity_alert', 'opportunity_application', 'opportunity_invite', 'opportunity_reminder', 'verification', 'company_review', 'company_plan', 'company_team',
    'talent_contact', 'cv_shared', 'mentor_request', 'mentor_profile', 'payout', 'refund', 'certification', 'security', 'moderation');
  unmetered boolean := new.kind in ('security', 'money', 'payout');
begin
  select * into pr from profiles where id = new.user_id;
  select whatsapp_number into wa from notification_contacts where user_id = new.user_id;
  v_phone := case when pr.phone_verified then normalize_msisdn(pr.phone) end;
  foreach ch in array array['push', 'email', 'sms', 'whatsapp'] loop
    select enabled into v_explicit from notification_preferences where user_id = new.user_id and channel = ch and kind = new.kind;
    select enabled into v_star from notification_preferences where user_id = new.user_id and channel = ch and kind = '*';
    addr := null;
    if ch = 'push' then
      ok := coalesce(v_explicit, v_star, true) and exists (select 1 from device_tokens where user_id = new.user_id);
    else
      ok := coalesce(v_explicit, case when important then (case when ch = 'whatsapp' then coalesce(v_star, true) else v_star end) end, false);
      if ch = 'email' then
        addr := case when coalesce(pr.email, '') ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then pr.email end;
      elsif ch = 'sms' then
        addr := v_phone;
      else
        addr := case when v_phone is not null and (wa is null or normalize_msisdn(wa) = v_phone) then v_phone end;
      end if;
      ok := ok and addr is not null;
      if ok and not unmetered then
        v_cap := case ch when 'email' then 20 else 5 end;
        ok := (select count(*) from notification_outbox where user_id = new.user_id and channel = ch and created_at > now() - interval '1 day') < v_cap;
      end if;
    end if;
    if ok then
      insert into notification_outbox (notification_id, user_id, channel, kind, title, body, to_address)
        values (new.id, new.user_id, ch, new.kind, left(_mask_contact_data(new.title), 200), left(_mask_contact_data(new.body), 500), addr);
    end if;
  end loop;
  return null;
end $$;
revoke execute on function enqueue_notification() from public, anon, authenticated;
