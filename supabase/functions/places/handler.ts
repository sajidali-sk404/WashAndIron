import { BOUNDS, type PlacesProvider } from "../_shared/providers/places.ts";
import { parseBody, z } from "../_shared/validate.ts";

const [west, south, east, north] = BOUNDS;
const point = {
  latitude: z.number().min(south).max(north),
  longitude: z.number().min(west).max(east),
};
const lang = z.enum(["ar", "en"]);
const Body = z.discriminatedUnion("action", [
  z.strictObject({
    action: z.literal("search"),
    query: z.string().trim().min(2).max(120),
    lang,
    ...point,
  }),
  z.strictObject({ action: z.literal("reverse"), lang, ...point }),
]);

export async function places(
  req: Request,
  provider: PlacesProvider,
): Promise<Response> {
  const body = await parseBody(req, Body);
  const { latitude, longitude } = body;
  return Response.json(
    body.action === "search"
      ? {
        places: await provider.search(body.query, body.lang, {
          latitude,
          longitude,
        }),
      }
      : await provider.reverse({ latitude, longitude }, body.lang),
  );
}
