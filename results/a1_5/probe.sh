E="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi"
q() { curl -sL --max-time 25 "$E?db=$1&term=$(python3 -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1]))" "$2")&retmax=0&retmode=json" | python3 -c "import json,sys;print(json.load(sys.stdin)['esearchresult']['count'])"; }
SP="Bacteroides fragilis"
echo "species: $SP"
echo -n "  Tier A  complete genomes                 : "; q assembly "\"$SP\"[Organism] AND \"Complete Genome\"[Assembly Level] AND \"latest refseq\"[filter]"
echo -n "  Tier B  RefSeq targeted loci 16S (NR_)   : "; q nuccore "\"$SP\"[Organism] AND biomol_rrna[PROP] AND refseq[filter] AND 1200:1600[SLEN]"
echo -n "  Tier B  all GenBank 16S 1200-1600nt      : "; q nuccore "\"$SP\"[Organism] AND \"16S ribosomal RNA\"[Title] AND 1200:1600[SLEN]"
