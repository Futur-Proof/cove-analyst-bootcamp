"""A local stand-in for the RentCast API, so week 3 needs no key and no network.

It behaves like the real thing in the ways that matter for the lessons:

  * it pages with `limit` and `offset`, and a short page means you are done
  * it returns real HTTP-shaped status codes, including 401 and 429
  * it counts requests against a monthly quota, like the real 50 request plan
  * its records have the same field names, the same nesting, and the same
    potholes: absent fields, null nested objects, missing prices, unknown
    bedroom counts, and property types Cove must reject

Use it exactly as you would use requests.get:

    from fake_rentcast import get

    r = get("/v1/listings/rental/long-term",
            params={"limit": 100, "offset": 0},
            headers={"X-Api-Key": "demo-key"})

    r.status_code   -> 200
    r.json()        -> a list of listing dicts
    r.headers       -> a dict

Nothing here touches the network. Read the source: it is 120 lines and it will
teach you as much about how APIs behave as the lessons do.
"""

import json
import pathlib

FIXTURES = pathlib.Path(__file__).resolve().parent.parent / "fixtures"

VALID_KEY = "demo-key"
QUOTA = 50
MAX_LIMIT = 100

# Module-level state, so it behaves like a real account across calls in one run.
_requests_used = 0
_force_429_every = 0   # set to 3 and every 3rd request fails with 429


class Response:
    """The parts of a requests.Response that the lessons use."""

    def __init__(self, status_code, payload, headers=None):
        self.status_code = status_code
        self._payload = payload
        self.headers = headers or {}
        self.text = json.dumps(payload)

    def json(self):
        return self._payload

    @property
    def ok(self):
        return 200 <= self.status_code < 300

    def raise_for_status(self):
        if not self.ok:
            raise RuntimeError(f"HTTP {self.status_code}: {self.text[:120]}")

    def __repr__(self):
        return f"<Response [{self.status_code}]>"


def reset(force_429_every=0):
    """Start a fresh month. Call this at the top of a script.

    force_429_every=3 makes every 3rd request return 429, so you can write and
    actually test retry logic without waiting for a real rate limit.
    """
    global _requests_used, _force_429_every
    _requests_used = 0
    _force_429_every = force_429_every


def usage():
    """How much quota you have burned this run."""
    return {"used": _requests_used, "limit": QUOTA, "remaining": QUOTA - _requests_used}


def _load_all():
    rows = []
    for page in (1, 2, 3):
        with open(FIXTURES / f"rentcast_page_{page}.json") as f:
            rows.extend(json.load(f))
    return rows


def get(path, params=None, headers=None):
    """Behaves like requests.get against the RentCast long-term rentals endpoint."""
    global _requests_used

    params = params or {}
    headers = headers or {}

    # Auth happens before anything else, and a bad key still costs you nothing.
    key = headers.get("X-Api-Key") or headers.get("x-api-key")
    if key != VALID_KEY:
        with open(FIXTURES / "error_401.json") as f:
            return Response(401, json.load(f))

    if path.rstrip("/") != "/v1/listings/rental/long-term":
        return Response(404, {"error": "Not Found", "message": f"No endpoint {path}"})

    _requests_used += 1

    # Simulated rate limiting. A 429 DOES consume a request in this model,
    # which is the pessimistic assumption and the one worth coding against.
    if _force_429_every and _requests_used % _force_429_every == 0:
        with open(FIXTURES / "error_429.json") as f:
            return Response(429, json.load(f), {"Retry-After": "2"})

    if _requests_used > QUOTA:
        return Response(429, {"error": "Quota Exceeded",
                              "message": f"{QUOTA} requests used this month"})

    try:
        limit = int(params.get("limit", 50))
        offset = int(params.get("offset", 0))
    except (TypeError, ValueError):
        return Response(400, {"error": "Bad Request",
                              "message": "limit and offset must be integers"})

    if limit < 1 or limit > MAX_LIMIT:
        return Response(400, {"error": "Bad Request",
                              "message": f"limit must be between 1 and {MAX_LIMIT}"})

    rows = _load_all()

    # Server-side filters the real API supports, and that you should push down
    # rather than filtering in Python after downloading everything.
    if params.get("propertyType"):
        rows = [r for r in rows if r.get("propertyType") == params["propertyType"]]
    if params.get("city"):
        rows = [r for r in rows if r.get("city") == params["city"]]
    if params.get("status"):
        rows = [r for r in rows if r.get("status") == params["status"]]

    page = rows[offset:offset + limit]

    return Response(200, page, {
        "X-Total-Available": str(len(rows)),
        "X-Request-Count": str(_requests_used),
        "Content-Type": "application/json",
    })
