---
name: rag-pipeline
description: Build retrieval-augmented generation - chunking documents, embeddings, vector search (sqlite-vec, pgvector, Chroma, Qdrant), reranking, citing sources. Use when an AI should answer from your own docs, code or notes.
license: MIT
---
# RAG pipeline

## Steps
1. **Ingest**: load docs (md, pdf, html, code), clean them (strip nav/boilerplate), keep metadata (source path/url, title, section, date).
2. **Chunk**: 300-800 tokens with 10-15% overlap; split on structure (headings, functions/classes for code), not mid-sentence. Prefix each chunk with its document title/section.
3. **Embed**: one embedding model for both docs and queries (e.g. bge, nomic-embed, gte, e5; llama.cpp can serve GGUF embedding models with `--embedding`). Re-embed everything if you change models.
4. **Store**: sqlite-vec or Chroma for small/local, pgvector if you already use Postgres, Qdrant for big. Store chunk text + metadata.
5. **Retrieve**: top-k 10-30 by vector similarity, **hybrid** with keyword/BM25 for names, error codes, identifiers.
6. **Rerank** (optional, big quality win): cross-encoder/reranker model keeps best 3-8.
7. **Generate**: prompt with the chunks, each labeled with its source; instruct to answer only from them and cite `[source]`; say "not found in the docs" otherwise.

## Quality
- Build a small eval set (20-50 questions with expected sources) and measure retrieval hit rate before tuning prompts.
- Most failures are retrieval failures: check what chunks came back.
- Update incrementally (hash files, re-index only changed ones).
- For code: index by symbol (function/class), include file path and signature in the chunk.
