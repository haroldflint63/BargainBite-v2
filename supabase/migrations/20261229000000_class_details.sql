-- Minutes, rooms, online classes, semester dates and reminders for classes.
-- Safe to run more than once. Older app versions keep working, because the
-- original columns stay and every new column is optional.

alter table user_classes
  add column if not exists course_id        text,
  add column if not exists title            text not null default '',
  add column if not exists start_minute     int,
  add column if not exists end_minute       int,
  add column if not exists room             text not null default '',
  add column if not exists online           boolean not null default false,
  add column if not exists starts_on        date,
  add column if not exists ends_on          date,
  add column if not exists reminder_minutes int;

alter table user_classes drop constraint if exists class_minutes_in_order;
-- Both times or neither. A check that comes out as null passes, so the second
-- line does not refuse a class without them.
alter table user_classes add constraint class_minutes_in_order check (
  (start_minute is null) = (end_minute is null)
  and start_minute >= 0 and end_minute > start_minute and end_minute <= 1440
);

alter table user_classes drop constraint if exists class_dates_in_order;
alter table user_classes add constraint class_dates_in_order check (
  starts_on is null or ends_on is null or ends_on >= starts_on
);

alter table user_classes drop constraint if exists class_reminder_in_range;
alter table user_classes add constraint class_reminder_in_range check (
  reminder_minutes is null or reminder_minutes between 0 and 1440
);

create index if not exists user_classes_course on user_classes (user_id, course_id);
