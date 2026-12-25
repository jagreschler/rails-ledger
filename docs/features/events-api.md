# Events API

`GET /api/domain_events` reads `domain_events` as JSON, ordered by id. A later QA environment can pull production events and replay them. This route only reads. It does not copy a database, and it does not run a replay.

## Pages

The page size is `Api::DomainEventsController::PAGE_SIZE` (500). The caller cannot set it. `page` selects that fixed slice. `after` is an event id, and the response is the first page of events with a greater id, which is how a client resumes. When `after` is present it is the cursor, and `page` is ignored. `next_page` is the path for the next request, or null when the page is short of 500.

A stored event is never updated or deleted. A full page is a closed range of ids. `expires_in 1.year, public: false, immutable: true` sends `Cache-Control: max-age=31556952, private, immutable`. The page also names the next page, even when that next page is still empty, so the cached body stays true after more events are appended. The short tail, and a 401, use `no_store` (`Cache-Control: no-store`) and the tail sends `next_page` null. A client stops there and asks again later. The list is one query: `ORDER BY id`, a limit of 500, and either an offset or an `id` lower bound.

`private` is there because the response is behind a token. A shared gateway cache would need the token in its cache key. Otherwise one caller could be served another caller's body.

Martin Fowler describes the log as the record of what happened, which is why an old page does not change: [Event Sourcing](https://martinfowler.com/eaaDev/EventSourcing.html). Microsoft describes the same pattern of appending events and rebuilding state by replay: [Event Sourcing pattern](https://learn.microsoft.com/en-us/azure/architecture/patterns/event-sourcing).

## Scrubbing

Production payloads hold real email addresses and password digests. A real digest never leaves production, because a bcrypt digest can be cracked offline if it leaks. `ScrubbedDomainEventSerializer` replaces `password_digest` instead of dropping it, so a replayed QA user can still sign in with `FakeData::GenerateFakeData::PASSWORD`. The replacement is the fixed string `ScrubbedDomainEventSerializer::FAKE_PASSWORD_DIGEST`, not a hash made at boot. Bcrypt uses a random salt, so a new digest on every restart would change pages we cache forever. To change the fake password, regenerate that constant and note that cached pages change. The serializer also rewrites `email_address` to `user-<id>@example.com` for that same user, on `user.created` and on later user events. A `filename` on `bank_csv.imported` is rewritten to the fixed string `import.csv`, because a bank file name can contain account digits. There is no switch to turn this off.

Greg Young describes anonymising a stream by replacing personal fields with stable stand-ins so the stream can still be replayed: [Anonymisation of EventStore data](https://discuss.kurrent.io/t/anonymisation-of-eventstore-data/2060).

## Auth

The controller skips the session login. `authenticate_with_http_token` reads the `Authorization: Bearer` value, and `ActiveSupport::SecurityUtils.secure_compare` checks it against `ENV["API_TOKEN"]`. A missing setting or a wrong token is 401. The token is not stored in the repo.

## Files

`app/controllers/api/domain_events_controller.rb` reads the page and sets the cache header. `app/queries/domain_event_page_query.rb` loads one page. `app/serializers/scrubbed_domain_event_serializer.rb` rewrites the payload. The returned fields are id, stream_id, stream_type, event_type, payload, and created_at.
