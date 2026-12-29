// Errors leave a function as `{ code, message }`. Clients translate `code`.
export class AppError extends Error {
  constructor(
    public readonly code: string,
    public readonly status = 400,
    message = code,
  ) {
    super(message);
  }
}

interface DbError {
  code?: string;
  message: string;
}

// Database functions raise a stable code as the message.
export function fromDb(error: DbError): AppError {
  if (error.code === "42501") return new AppError("not_allowed", 403);
  if (error.code === "P0001" && /^[a-z_]+$/.test(error.message)) {
    return new AppError(
      error.message,
      error.message === "not_found" ? 404 : 409,
    );
  }
  return new AppError("internal_error", 500);
}

export function errorResponse(error: unknown): Response {
  const known = error instanceof AppError
    ? error
    : new AppError("internal_error", 500);
  if (known.status >= 500) {
    // Only the code and error class: messages may carry personal data.
    console.error("function_error", known.code, (error as Error)?.name);
  }
  return Response.json({ code: known.code, message: known.message }, {
    status: known.status,
  });
}

export function handle(
  run: (req: Request) => Promise<Response>,
): (req: Request) => Promise<Response> {
  return async (req) => {
    try {
      return await run(req);
    } catch (error) {
      return errorResponse(error);
    }
  };
}
