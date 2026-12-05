-- H14b · ORGA : index de tête sur les clés étrangères de need_media (l'index partiel need_media_mission_idx ne couvre pas la clé complète).
create index if not exists need_media_added_by_idx on need_media (added_by);
create index if not exists need_media_mission_fk_idx on need_media (mission_id);
