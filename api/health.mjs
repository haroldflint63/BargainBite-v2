// Says which services have a key. It calls none of them, so a check is free.

const keys = {
  assistant: 'GROQ_API_KEY',
  recipe_search: 'PINECONE_API_KEY',
  receipt_reader: 'OCR_SPACE_API_KEY',
  receipt_names: 'COHERE_API_KEY',
};

export function GET() {
  return Response.json(
    {
      status: 'ok',
      configured: Object.fromEntries(
        Object.entries(keys).map(([service, key]) => [service, Boolean(process.env[key])]),
      ),
    },
    { headers: { 'Cache-Control': 'no-store' } },
  );
}
