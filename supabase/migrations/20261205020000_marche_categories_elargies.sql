-- Catégories de la marketplace élargies : les mêmes que celles proposées à la publication d'une offre.
-- Additive : aucune catégorie existante n'est modifiée ni retirée. L'administration continue d'en ajouter (marketplace_admin).
insert into marketplace_categories (slug, label, position)
select v.slug, v.label, v.position from (values
  ('maison-et-deco', 'Maison et déco', 100),
  ('artisanat', 'Artisanat', 150),
  ('beaute-et-cosmetiques-naturels', 'Beauté et cosmétiques naturels', 160),
  ('bijoux-et-accessoires', 'Bijoux et accessoires', 170),
  ('couture-et-textile', 'Couture et textile', 180),
  ('maroquinerie', 'Maroquinerie', 190),
  ('menuiserie-et-mobilier', 'Menuiserie et mobilier', 200),
  ('metal-et-soudure', 'Métal et soudure', 210),
  ('electronique-et-robotique', 'Électronique et robotique', 220),
  ('informatique-et-accessoires', 'Informatique et accessoires', 230),
  ('livres-et-supports-de-cours', 'Livres et supports de cours', 240),
  ('fournitures-et-papeterie', 'Fournitures et papeterie', 250),
  ('imprimerie-et-communication-visuelle', 'Imprimerie et communication visuelle', 260),
  ('agriculture-et-elevage', 'Agriculture et élevage', 270),
  ('energie-et-environnement', 'Énergie et environnement', 280),
  ('sante-et-bien-etre', 'Santé et bien-être', 290),
  ('sport-et-loisirs', 'Sport et loisirs', 300),
  ('jeux-et-jouets', 'Jeux et jouets', 310),
  ('batiment-et-construction', 'Bâtiment et construction', 320),
  ('solutions-numeriques', 'Solutions numériques', 330),
  ('projets-et-licences', 'Projets et licences', 350)
) as v(slug, label, position)
where not exists (select 1 from marketplace_categories c where c.slug = v.slug or lower(c.label) = lower(v.label))
on conflict (slug) do nothing;
