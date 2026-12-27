import os, re, json, time, base64, datetime, requests
from urllib.parse import urljoin, urlparse
from bs4 import BeautifulSoup

# Official websites only. Add more lines here.
SOURCES = {
    "Public Service Commission": "https://psc.go.ug",
    "Health Service Commission": "https://hsc.go.ug",
    "Ministry of Education and Sports": "https://www.education.go.ug",
    "Ministry of Health": "https://health.go.ug",
    "Ministry of Public Service": "https://www.publicservice.go.ug",
    "Uganda Revenue Authority": "https://ura.go.ug",
    "Uganda Police Force": "https://www.upf.go.ug",
    "Uganda Airlines": "https://www.ugandairlines.com",
    "Public Service Commission portal": "https://vacancies.psc.go.ug",
    "Uganda Communications Commission": "https://www.ucc.co.ug",
    "Uganda Railways Corporation": "https://urc.go.ug",
}
DB = "https://tepzybhcvnydwetxupic.supabase.co/rest/v1"
KEY = os.environ["SUPABASE_SECRET"]
GEMINI = os.environ["GEMINI_KEY"]
MODEL = "gemini-3.5-flash-lite"
H = {"apikey": KEY, "Content-Type": "application/json"}
WEB = {"User-Agent": "Mozilla/5.0 (JobsUG)"}
WORDS = re.compile(r"vacanc|job|advert|career|recruit", re.I)
TODAY = datetime.date.today().isoformat()

def db(method, path, **kw):
    r = requests.request(method, f"{DB}/{path}", headers=H, timeout=30, **kw)
    if not r.ok:
        raise RuntimeError(r.text)
    return r.json() if method == "get" else None

def host(url):
    return urlparse(url).netloc.lower().removeprefix("www.")

def links(url):
    r = requests.get(url, headers=WEB, timeout=30)
    r.raise_for_status()
    out = {}
    for a in BeautifulSoup(r.text, "html.parser").find_all("a", href=True):
        full = urljoin(url, a["href"]).split("#")[0]
        d = host(full)
        same = d == host(url) or d.endswith("." + host(url))
        pdf_on_job_page = full.lower().endswith(".pdf") and WORDS.search(urlparse(url).path)
        if same and (pdf_on_job_page or WORDS.search(full + " " + a.get_text())):
            out[full] = 1
    return list(out)

def extract(url, org):
    r = requests.get(url, headers=WEB, timeout=60)
    r.raise_for_status()
    if len(r.content) > 10_000_000:
        return []
    ask = (f"Today is {TODAY}. From this page of {org}, list only real job vacancies "
           "still open. Never guess. Skip tenders, shortlists, results, news and "
           "anything asking applicants to pay. Return a JSON array of objects with "
           "title, org, details (max 200 characters: how to apply and key "
           "requirement), deadline (YYYY-MM-DD). Return [] if none or no clear deadline.")
    if r.content[:4] == b"%PDF":
        doc = {"inline_data": {"mime_type": "application/pdf",
                               "data": base64.b64encode(r.content).decode()}}
    else:
        text = BeautifulSoup(r.text, "html.parser").get_text(" ", strip=True)
        doc = {"text": text[:40000]}
    g = requests.post(
        f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent",
        headers={"x-goog-api-key": GEMINI}, timeout=120,
        json={"contents": [{"parts": [{"text": ask}, doc]}],
              "generationConfig": {"responseMimeType": "application/json"}})
    g.raise_for_status()
    return json.loads(g.json()["candidates"][0]["content"]["parts"][0]["text"])

seen = {x["url"] for x in db("get", "seen_links?select=url&limit=100000")}
have = {(x["title"].lower(), x["org"].lower())
        for x in db("get", "jobs?select=title,org&order=id.desc&limit=1000")}
done = added = 0

for org, home in SOURCES.items():
    try:
        found = links(home)
        pages = [u for u in found if not u.lower().endswith(".pdf")][:5]
        for p in pages:
            try:
                found += links(p)
            except Exception:
                pass
    except Exception as e:
        print("SKIPPED SITE", org, e)
        continue
    found = list(dict.fromkeys(found))
    pdfs = [u for u in found if u.lower().endswith(".pdf") and u not in seen]
    pdfs = sorted(pdfs, key=lambda u: re.findall(r"/20\d\d/\d\d/", u), reverse=True)[:8]
    web = [home] + [u for u in found if not u.lower().endswith(".pdf")][:4]
    new = pdfs + web  # vacancy pages change, so read them every time
    print(org, "new PDFs:", len(pdfs), "pages:", len(web))
    for url in new:
        if done >= 90:
            break
        done += 1
        try:
            jobs = extract(url, org)
            print("  read", url, "-> open jobs:", len(jobs))
            for j in jobs:
                title = str(j.get("title") or "").strip()
                who = str(j.get("org") or org).strip()
                end = str(j.get("deadline") or "")
                datetime.date.fromisoformat(end)
                if not title or end < TODAY or (title.lower(), who.lower()) in have:
                    continue
                db("post", "jobs", json={"type": "job", "title": title[:150], "org": who,
                   "details": str(j.get("details") or "")[:250], "deadline": end, "link": url})
                have.add((title.lower(), who.lower()))
                added += 1
                print("ADDED", title, "|", who)
            if url.lower().endswith(".pdf"):
                db("post", "seen_links", json={"url": url})
        except Exception as e:
            print("ERROR", url, str(e)[:300])
        time.sleep(6)

print("Total added:", added)
