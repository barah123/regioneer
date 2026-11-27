# A2.3 — oligo verification against primary records

**Started 25 November 2026.** Rule, as the project lead set it: every sequence comes from the
paper that originated it. **No secondary source, no review, no protocol page.** A sequence from
recall is not a retrieved record — the same failure that produced the wrong *Prevotella* example
in D44.

Scope for this pass is **two assays, V4 and V3–V4**, deliberately. They are enough to run the
five habitats end to end. V1–V3, V1–V2 and full-length land after. If verification is slower than
expected the cost is assay breadth, not the result.

---

## Verified

### A symmetry check, applied at the project lead's direction, that changed the row

Klindworth was rejected as a source for 515F/806R because it tabulates those citing Caporaso.
The project lead asked for the same test on 341F/785R before the row was frozen, on the ground
that applying a standard asymmetrically inside one table is worse than the gap it was protecting
against.

**The test lands, and the row was wrong.** Klindworth's Materials and Methods reads:

> Primer pairs were: (i): S-D-Bact-0341-b-S-17, 5′-CCTACGGGNGGCWGCAG-3′ **(32)**, and
> S-D-Bact-0785-a-A-21, 5′-GACTACHVGGGTATCTAATCC-3 **(32)**

Both carry the same citation. Reference 32 resolves, in Klindworth's own reference list, to
**Herlemann et al. 2011, ISME J 5:1571–1579, doi 10.1038/ismej.2011.41, PMC3176514**.

Herlemann was then read directly. It gives both sequences in Materials and Methods under *PCR
and 454 sequencing*, names them **Bakt_341F** and **Bakt_805R**, and states they were *"designed
using an in-house program for broad-range 16S rRNA primer design"* — designed in that study,
cited to no earlier source. **Herlemann is the primary record; Klindworth is secondary for these
two sequences exactly as it is for 515F/806R.**

`citation_doi` was changed from Klindworth to Herlemann. Klindworth stays in `verified_from`,
where it is now worth more than a citation: it is a **second independent transcription of both
sequences that agrees character for character** with the originating paper.

The systematic `S-D-Bact-…` names remain the `oligo_id`. Those are Klindworth's contribution and
are the unambiguous handle — which matters here, because **the two papers disagree on the
position label of the reverse oligo**: Herlemann calls it 805R and Klindworth numbers it 0785,
for one identical sequence. That is recorded in the row's note.

### V3–V4 — complete

Both oligos originate in **Herlemann et al. 2011, *ISME J* 5:1571–1579, doi
10.1038/ismej.2011.41**, read at PMC3176514, Materials and Methods, *PCR and 454 sequencing*.
Independently read at PMC3592464 (Klindworth 2013), *Amplification*, primer pair (i), which
attributes them to Herlemann.

| oligo_id | name in the originating paper | direction | sequence | degeneracy |
| --- | --- | --- | --- | ---: |
| `S-D-Bact-0341-b-S-17` | Bakt_341F | forward | `CCTACGGGNGGCWGCAG` | 8 |
| `S-D-Bact-0785-a-A-21` | Bakt_805R | reverse | `GACTACHVGGGTATCTAATCC` | 9 |

Klindworth states the pair "generates an amplicon of 464 bp" and "covers the HV regions 3–4",
and calls it the most promising bacterial pair in that evaluation. **That amplicon figure is
Klindworth's measurement, not Herlemann's**, and is recorded on the assay row as such.

**An internal check that the retrieval is self-consistent.** Klindworth's naming encodes the
oligo length: `0341-b-S-17` is 17 nt and `0785-a-A-21` is 21 nt. Both sequences are exactly those
lengths. This is checked in code when the table is written, so a transcription slip of one base
fails rather than passes silently.

The degeneracies are **computed from the sequences, not copied**, and `oligos_load()` refuses a
row whose stated degeneracy disagrees with its own sequence. That guard was tested and bites.

Written to `regioneer/inst/extdata/oligos.tsv` and `assays.tsv` under D68's two-table schema.
`read_length` and `min_merge_overlap` on the assay row are **run parameters, not properties of
the oligos**, and are not taken from the paper.

### 806RB — verified, and unpaired

Retrieved from the originating record: **Apprill, McNally, Parsons & Weber 2015, *Aquatic
Microbial Ecology* 75:129–137, doi 10.3354/ame01753** — the DOI read off page 1 of the paper, not
recalled — from the open-access PDF at `int-res.com/articles/ame_oa/a075p129.pdf`, Materials and
Methods, *Primer coverage evaluation and re-design*, and again in Results.

| oligo_id | name | direction | sequence | degeneracy |
| --- | --- | --- | --- | ---: |
| `806RB_Apprill2015` | 806RB | reverse | `GGACTACNVGGGTWTCTAAT` | 24 |

**Three checks, none of them trust.** The paper states the sequence **twice** and the two
statements agree. It describes the revision as replacing *"the 'H' degeneracy in the original
806R primer with a 'N'"*, and that claim was tested against both sequences in code: they differ
at exactly one position, and it is H→N. And the degeneracy is computed, not copied.

**It is written as an unpaired oligo**, because no forward oligo for a V4 assay has been verified
from a primary record. No assay row uses it, which the loaders accept.

### The symmetry test caught a second case

Apprill quotes both 515F and 806R —
`GTG CCA GCM GCC GCG GTA A` and `GGA CTA CHV GGG TWT CTA AT` — and attributes them, in the same
sentence, to **"(Caporaso et al. 2011)"**. So Apprill is secondary for those two exactly as
Klindworth was for 341F/785R. **Neither sequence was written.** That is now twice that applying
the test to a paper I was about to rely on moved the citation or blocked the row; it is cheaper
than it looks and should stay standard.

---

## V4 — oligos verified, 26 November 2026; assay pairing deliberately not written

**Both 515F and 806R are now verified from a primary record.** The access obstacle described
below was closed, not worked around: the same `ismej20128x5.doc` whose download this document
earlier called blocked did in fact land (see the revisited section below), and its own text
named the exact file that holds the sequences — **Supplementary File 1**, `ismej20128x2.txt` —
which was then retrieved directly, past PMC's proof-of-work gate, via a real browser session.

**Source: Caporaso et al. 2012, *ISME J* 6:1621–1624, doi 10.1038/ismej.2012.8, PMC3400413**
(confirmed via `efetch db=pmc`, not recalled), Supplementary File 1, the two tables headed
"515F (forward primer) PCR primer sequence" and "806R (reverse primer) PCR primer sequence".
Neither table cites an earlier source for the sequence it gives.

| oligo_id | direction | sequence | degeneracy |
| --- | --- | --- | ---: |
| `515F_Caporaso2012` | forward | `GTGCCAGCMGCCGCGGTAA` | 2 |
| `806R_Caporaso2012` | reverse | `GGACTACHVGGGTWTCTAAT` | 18 |

Both are the **primer field only** — each deposited PCR primer in the supplementary file also
carries an Illumina adapter, a pad, and a linker (and, for the reverse primer, one of 2,167
Golay barcodes), none of which is part of the primer itself and none of which is stored.
`806R_Caporaso2012`'s reverse-primer field was checked constant across the full 2,167-row
barcode listing before being treated as a single sequence.

Caporaso 2011 PNAS's own main text and SI were read in full earlier in this pass (below) and
confirmed **not** to contain this sequence in any form; it exists, in this project's verified
record, only in the 2012 Supplementary File.

Written to `oligos.tsv`. **Not written: a `V4` row in `assays.tsv`.** 515F now has two candidate
reverse partners verified in the table — `806R_Caporaso2012` (its contemporaneous pair) and
`806RB_Apprill2015` (the field's current revision) — and no retrieved record states either as
"the" V4 pair. Picking one is a baseline-substitution choice under `CLAUDE.md`, not a retrieval
step; it is raised as **Q31** in `OPEN_QUESTIONS.md` rather than decided here.

## Earlier in this pass — the access obstacle, before it was closed

| source attempted | outcome |
| --- | --- |
| Caporaso et al. 2011 PNAS, PMC3063599 | Main text names the pair as F515/R806 and gives the *E. coli* 533–786 coordinates, but **no sequences**. They are in Fig. 1 and the SI. |
| its SI PDF, `1000080107_pnas.201000080SI.pdf` | PMC instance URL returns an HTML stub, not the PDF. Publisher URL returns **HTTP 403**. |
| Caporaso et al. 2012 ISME J, PMC3400413 | Main text gives **no sequences**; directs to Supplementary Methods. |
| its Supplementary Methods, `ismej20128x5.doc` | PMC serves a 1,817-byte **"Preparing to download…" JS interstitial** rather than the file. |
| Apprill et al. 2015, *Aquat Microb Ecol* (806RB) | **Retrieved** after the 429 expired. 806RB verified. 515F and 806R appear there but cited to Caporaso, so unusable for them. |
| Europe PMC supplementary-files API, `PMC3063599` | `HEAD` returns 200 but `GET` returns 190 bytes of HTML, not a package. `PMC3400413` returns **503**. |
| Parada et al. 2016, *Environ Microbiol* (515F-Y) | Wiley, no accessible full text. The PMC id returned by `elink` for its PMID resolves to an **unrelated 2026 article**, so that link is wrong and was not used. |

**What was deliberately not done.** The sequences for 515F, 806R, 515F-Y and 806RB appear in
search-result summaries and in many secondary pages. None was taken. Klindworth 2013 also
tabulates 515F and 806R, but for those two oligos it is a secondary source citing Caporaso, so it
is not usable for them even though it is the primary record for the V3–V4 pair.

**Why the variant question makes this worth waiting for.** 515F and 806R each have widely-used
modified forms — the project lead's point — and much of the field now runs the modified ones. A
table saying "515F" without saying which variant is ambiguous in a way that changes taxon
coverage. Writing an unverified sequence now would put exactly that ambiguity into the frozen
reference layer.

### Caporaso 2011/2012 revisited, 26 November 2026, via a real browser session

A real Chrome session (not curl, not WebFetch) was used to pass PNAS's Cloudflare
bot-challenge and confirm, directly rather than inferred from a 403, what each paper's
Supporting Information actually contains.

**Caporaso 2011 PNAS SI: read in full, 6 of 6 pages. It does not contain the primer
sequences.** It is Tables S1–S5 only (quality-filter statistics, Bray-Curtis distances, per-
sample read counts, Procrustes M² and P values, rarefaction comparisons) — exactly what the
main-text Methods section cites them for. **This is now a confirmed absence, not an access
failure**: the document was fully read and the sequences are genuinely not in it, in any form
(text, figure, table, or SI).

**Caporaso 2012 ISME J Supplementary Methods: at this point in the pass, still judged
inaccessible — wrongly, as it turned out.** The file sits behind PMC's own proof-of-work (PoW)
anti-bot challenge (`cloudpmc-viewer-pow`, a client-side JS computation gating the binary),
distinct from Cloudflare. Three routes were tried: direct browser navigation (triggered a
download that did not appear to materialize anywhere accessible in this session, within the
wait checked at the time); Google's document-viewer proxy (fetches the PoW interstitial page
itself, since the proxy does not execute PMC's challenge script); curl (blocked outright, as
found earlier).

**Correction, same day.** The browser-navigation download had in fact succeeded each time it
was tried — the PoW computation simply took longer than the wait this pass checked for. The
project lead opened the resulting `.doc` directly (Finder, a GUI editor) and supplied its full
text, which named the exact file holding the sequences, **Supplementary File 1**
(`ismej20128x2.txt`). That file was then fetched directly, via a real browser session, past the
same PoW gate, and both 515F and 806R were read from it — see the V4 section above.

**Parada 2016 (515F-Y): confirmed closed, not merely unresolved.** The earlier PMC id
(PMC13788872) was traced to its source: `elink` was called with the default link name
(`pubmed_pmc_refs`, articles that *cite* this one) rather than the one that would give the
paper's own full text (`pubmed_pmc`). Re-run with the correct link name explicitly: **no
linksetdbs returned at all.** This PubMed record (PMID 26271760) has no PMC full-text version.
Wiley does not deposit this journal's content in PMC's open-access subset. Nothing was read
from the earlier wrong link; it was discarded unread, as recorded at the time.

### Routes not yet tried

- NCBI's `efetch db=pmc&retmode=xml` **worked** and is how Klindworth's full text and reference
  list were read; it is now the default route. It returns metadata only for articles outside the
  open-access subset, which is what happened for Herlemann (8.7 KB), so the PMC web page was used
  there instead. `oa.fcgi` returned 404 on all three ids tried, on both the `ncbi.nlm.nih.gov`
  and `pmc.ncbi.nlm.nih.gov` hosts.
- PNAS SI through a different mirror or the DOI resolver.
- `int-res.com` for Apprill: **queued as a background task** that sleeps out the Retry-After and
  then fetches, rather than blocking the day's work on a rate limit. Output lands in
  `results/a2_3_apprill_fetch.txt`.
- The Earth Microbiome Project's *published* primer paper rather than its protocol page — a
  protocol page is excluded by the rule.
- Interlibrary or institutional access for the Wiley and AME articles.

**Status: V3–V4 verified and written. All three V4-relevant oligos now verified and written —
`806RB_Apprill2015`, `515F_Caporaso2012`, `806R_Caporaso2012` — each individually, from its own
primary record. No `V4` row exists in `assays.tsv`: which of the two candidate reverse partners
pairs with 515F is a baseline-choice decision, raised as Q31 in `OPEN_QUESTIONS.md` rather than
picked here. The five-habitat run can execute on V3–V4 alone today; it would report one assay
rather than two until Q31 is resolved.
