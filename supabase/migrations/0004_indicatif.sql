-- Ajoute +221 aux numéros sénégalais déjà enregistrés sans indicatif.
update public.profiles
set phone = '+221' || regexp_replace(phone, '[\s.\-]', '', 'g')
where regexp_replace(phone, '[\s.\-]', '', 'g') ~ '^(7|3)[0-9]{8}$';
