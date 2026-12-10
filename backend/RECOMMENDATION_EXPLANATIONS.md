# Recommendation explanations

The existing deterministic recommender remains authoritative for candidate
selection, compatibility, prices, and ranking. The API can optionally use
Gemini 4 Hydrogen to select from server-built explanation facts; the backend
renders every sentence and merchant link from those validated facts. Gemini
structured output is checked against the supplied claim/source IDs. Requests
are stateless, contain no account identifier, and never include a user ID.
Missing credentials, provider errors, invalid output, and timeouts use the same
deterministic bilingual renderer.

Set `GEMINI_API_KEY` in the backend runtime to enable AI. The key is never sent
to or stored in Flutter. Provider latency is bounded by
`RECOMMENDATION_AI_TIMEOUT_SECONDS` (capped at ten seconds), and valid
selections are cached in-process for one hour.

Recommendation responses include merchant offer URLs already attached to
catalog products. There is currently no curated learning-resource catalog in
the repository. No article or YouTube links are generated or searched for.
To add learning resources later, provide reviewed records containing a stable
ID, title, language, resource type, relevant use cases, and a verified public
URL; the feature should only render those curated records.
