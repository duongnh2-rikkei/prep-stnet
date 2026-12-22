create table progress (
    learner_id   varchar(36) not null,
    course_id    varchar(32) not null,
    lesson_id    varchar(16) not null,
    completed_at timestamptz not null default now(),
    source       varchar(8)  not null check (source in ('auto', 'manual')),
    primary key (learner_id, course_id, lesson_id)
);
create table draft (
    learner_id varchar(36) not null,
    course_id  varchar(32) not null,
    lesson_id  varchar(16) not null,
    code       text        not null,
    updated_at timestamptz not null default now(),
    primary key (learner_id, course_id, lesson_id)
);
