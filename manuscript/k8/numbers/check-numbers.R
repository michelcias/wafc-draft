## E12.3a: o texto contra a fonte. Termina em "OK" ou para no stop().
## Uso: Rscript manuscript/k8/numbers/check-numbers.R
##  1. recalcula os numeros das fontes e compara com numbers_8.tex;
##  2. cada macro usada nos rascunhos esta definida, e cada definida e usada;
##  3. nenhum numero empirico digitado sobra nos rascunhos (excecoes abaixo).
args <- commandArgs(trailingOnly = FALSE)
here_numbers <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
options(numbers.write = FALSE)
source(file.path(here_numbers, "make-numbers.R"))

old <- readLines(file.path(here_numbers, "numbers_8.tex"))
if (!identical(old, numbers_tex)) stop("numbers_8.tex difere das fontes: rode make-numbers.R")

files <- list.files(dirname(here_numbers), "^(ms|supp)-.*\\.tex$", full.names = TRUE)
## sem comentarios (o % nao escapado ate o fim da linha)
text <- lapply(files, function(f) sub("(?<!\\\\)%.*$", "", readLines(f), perl = TRUE))
names(text) <- basename(files)
hits <- function(re) do.call(rbind, lapply(names(text), function(f) {
  m <- regmatches(text[[f]], gregexpr(re, text[[f]], perl = TRUE))
  if (!sum(lengths(m))) return(NULL)
  data.frame(file = f, line = rep(seq_along(m), lengths(m)), token = unlist(m))
}))

used <- hits("\\\\num[A-Z][A-Za-z]*")
name <- sub("^\\\\", "", used$token)
undef <- setdiff(name, names(numbers))
if (length(undef)) stop("macro usada sem definicao: ", paste(undef, collapse = ", "))
unused <- setdiff(names(numbers), name)
if (length(unused)) stop("macro definida e nao usada: ", paste(unused, collapse = ", "))
for (k in names(numbers)) {
  w <- used[name == k, ]
  cat(sprintf("%-26s %-7s %s\n    em %s\n", k, numbers[[k]]$value, numbers[[k]]$source,
              paste(sprintf("%s:%d", w$file, w$line), collapse = " ")))
}

## Excecoes: constantes matematicas, literatura, nomes e o desenho fixado antes dos ajustes
## (desenho-E11.2c.md) ou os padroes do software.
allow <- list(
  ## E12.2h: o rosto (o \vspace e o corpo da fonte do template) e o n do desenho da §5
  "ms-0-front.tex" = c("0.8", "11.5", "1000"),
  "ms-1-introduction.tex" = c("500", "1000", "2000"),        # o n do desenho da §5
  "ms-2-model.tex" = "1993",                             # chave de citacao
  "ms-3-theory.tex" = "1000",                            # o n do exemplo (rem:wide)
  "ms-4-computation.tex" = c("5000", "1000"),            # regra do motor auto (D133)
  ## §5: o desenho da simulacao (wafc-studies/config/): n, teste, constantes, ruido da null,
  ## as 100 replicas
  "ms-5-simulation.tex" = c("250", "500", "1000", "2000", "100", "10900",
                            "3 of 16", "6 of 24", "0.9"),
  ## Carslaw 2005 (10% antes de 2002); o desenho (periodo, 30%); a unidade (100 ppb)
  "ms-6-application.tex" = c("10\\%", "30\\%", "100", "1998", "2002", "2004"),
  "ms-7-discussion.tex" = c("500", "1000", "2000"),        # o n do desenho da §5 (E12.2i)
  "ms-8-back.tex" = c("2026", "4.0", "1.7"),             # atribuicao, licenca, \bibhang
  "supp-0-front.tex" = "11.5",                           # corpo da fonte
  "supp-S01-notation-objects.tex" = "2.3",               # secao do artigo
  "supp-S02-identification-periodized-basis.tex" = "1993",
  "supp-S03-approximation-wavelet-spaces.tex" = "1993",
  "supp-S05-oracle-inequality.tex" = c("1.6", "120", "192"),
  "supp-S06-rates.tex" = c("0.146", "120", "192", "384", "1.6", "3.2"),  # e equacoes do artigo
  "supp-S07-recovery-block-structure-thresholding.tex" = c("256", "512"),
  ## S9: o desenho (wafc/R/dgp.R, wafc-studies/config/), as grades e os padroes dos metodos,
  ## a referencia do VCBART (D121)
  "supp-S09-simulation.tex" = c(
    "1.4", "0.4", "0.40", "0.10", "0.8", "0.72", "0.018", "3.5", "0.08", "0.92", "1.5", "0.5",
    "0.62", "0.1", "2.3", "20261006", "2000", "1000", "500", "250", "256", "255", "249", "120",
    "160", "240", "100", "6120", "10900", "2026", "281", "308", "5\\%", "95\\%"))
res <- hits(paste0("\\d+ of (the )?\\d+|\\d+\\.\\d+(\\\\%)?|\\d+,\\d{3}|\\d+\\\\%|(?<![\\d{])\\d{3,}"))
## fora: enderecos, DOI e localizadores de citacao ou de resultado (S3.1, Section~3.6)
for (i in seq_len(NROW(res))) {
  l <- text[[res$file[i]]][res$line[i]]
  l <- gsub("\\\\(url|cite\\w*)(\\[[^]]*\\])*\\{[^}]*\\}|\\[(Section|Theorem|Lemma|eq\\.)[^]]*\\]|S\\d+\\.\\d+|(Section|Assumption|Theorem|Lemma|Proposition|Corollary|Definition|Remark|equation)s?[~ ]\\(?\\d+\\.\\d+\\)?|\\(\\d\\.\\d\\)|\\\\apptime\\{[^}]*\\}|Crown 2026|information 2026|uk-air\\S*", "", l)
  res$keep[i] <- grepl(res$token[i], l, fixed = TRUE) &&
    !res$token[i] %in% allow[[res$file[i]]]
}
left <- res[which(res$keep), c("file", "line", "token")]
if (NROW(left)) {
  print(left, row.names = FALSE)
  stop(nrow(left), " numero(s) digitado(s) sem macro nem excecao")
}
cat(sprintf("OK: %d macros, %d usos, %d rascunhos\n", length(numbers), nrow(used), length(files)))
