-- Additif : notifications quand le département d'un compte change d'état.
-- 1. Le département devient « vérifié » : les comptes rattachés sont prévenus (leurs onglets s'ouvrent).
-- 2. Un rattachement est retiré : le compte est prévenu.

create or replace function _trg_dept_verified_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  if new.status = 'verified' and old.status is distinct from 'verified' then
    for r in select user_id from department_accounts where department_id = new.id loop
      perform notify_user(r.user_id, 'department', 'Département vérifié', 'Le département « ' || new.name || ' » est vérifié : tous les onglets de votre espace sont ouverts.', jsonb_build_object('department', new.id));
    end loop;
  end if;
  return new;
end $$;
revoke all on function _trg_dept_verified_notify() from public, anon, authenticated;
drop trigger if exists dept_verified_notify on departments;
create trigger dept_verified_notify after update of status on departments for each row execute function _trg_dept_verified_notify();

create or replace function _trg_dept_account_removed_notify() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  perform notify_user(old.user_id, 'department', 'Rattachement retiré', 'Votre compte n''est plus rattaché à un département. Écrivez à l''administrateur si c''est une erreur.', jsonb_build_object('department', old.department_id));
  return old;
exception when others then
  return old; -- une notification ratée ne doit jamais bloquer la suppression d'un compte
end $$;
revoke all on function _trg_dept_account_removed_notify() from public, anon, authenticated;
drop trigger if exists dept_account_removed_notify on department_accounts;
create trigger dept_account_removed_notify after delete on department_accounts for each row execute function _trg_dept_account_removed_notify();
