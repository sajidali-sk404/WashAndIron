import { fail } from "../core.ts";
import type { Env } from "../env.ts";

export interface Point {
  latitude: number;
  longitude: number;
}
export interface Place extends Point {
  title: string;
  subtitle: string;
}
export interface AddressGuess {
  district: string;
  street: string;
}
export type Lang = "ar" | "en";

/** Finds places by name, and names the place under a pin. */
export interface PlacesProvider {
  search(query: string, lang: Lang, near: Point): Promise<Place[]>;
  reverse(point: Point, lang: Lang): Promise<AddressGuess>;
}

/** Saudi Arabia: west, south, east, north. */
export const BOUNDS = [34.4, 16.2, 55.8, 32.3] as const;

interface Feature {
  geometry: { coordinates: [number, number] };
  properties: Record<string, string | undefined>;
}

/**
 * Photon searches OpenStreetMap. The public server is for development and light
 * use; set PHOTON_URL to our own server, in Saudi Arabia, for production.
 */
export class PhotonProvider implements PlacesProvider {
  constructor(
    private readonly base = "https://photon.komoot.io",
    private readonly request: typeof fetch = (input, init) => fetch(input, init),
    private readonly agent = "laundry-pickup-app/1.0",
  ) {}

  private async load(
    path: string,
    params: Record<string, string>,
  ): Promise<Feature[]> {
    let response: Response;
    try {
      response = await this.request(
        `${this.base}${path}?${new URLSearchParams(params)}`,
        {
          // The public server refuses programs that do not name themselves.
          headers: { "User-Agent": this.agent },
          signal: AbortSignal.timeout(8000),
        },
      );
    } catch {
      fail("places_unavailable");
    }
    if (!response.ok) {
      await response.body?.cancel();
      fail("places_unavailable");
    }
    const body = await response.json() as { features?: Feature[] };
    return Array.isArray(body?.features) ? body.features! : [];
  }

  // "default" gives the local name, which is Arabic here.
  private lang = (lang: Lang) => (lang === "en" ? "en" : "default");

  /** Around the map first (about 50 km), then the whole country. */
  async search(query: string, lang: Lang, near: Point): Promise<Place[]> {
    const [west, south, east, north] = BOUNDS;
    const { latitude, longitude } = near;
    const around = [
      Math.max(west, longitude - 0.5),
      Math.max(south, latitude - 0.5),
      Math.min(east, longitude + 0.5),
      Math.min(north, latitude + 0.5),
    ];
    const found = await this.searchIn(query, lang, near, around);
    return found.length
      ? found
      : await this.searchIn(query, lang, near, BOUNDS);
  }

  private async searchIn(
    query: string,
    lang: Lang,
    near: Point,
    box: readonly number[],
  ): Promise<Place[]> {
    const features = await this.load("/api", {
      q: query,
      lang: this.lang(lang),
      limit: "6",
      lat: String(near.latitude),
      lon: String(near.longitude),
      bbox: box.map((v) => v.toFixed(4)).join(","),
    });
    const seen = new Set<string>();
    return features.flatMap(({ geometry, properties: p }) => {
      const title = p.name ?? p.street ?? p.district;
      if (!title || p.countrycode !== "SA") return [];
      const parts = [p.street, p.district, p.city, p.state];
      const subtitle = [...new Set(parts)]
        .filter((v) => v && v !== title).slice(0, 3)
        .join(lang === "ar" ? "، " : ", ");
      if (seen.has(title + subtitle)) return [];
      seen.add(title + subtitle);
      const [longitude, latitude] = geometry.coordinates;
      return [{ title, subtitle, latitude, longitude }];
    });
  }

  async reverse(point: Point, lang: Lang): Promise<AddressGuess> {
    const [first] = await this.load("/reverse", {
      lat: String(point.latitude),
      lon: String(point.longitude),
      lang: this.lang(lang),
    });
    const p = first?.properties ?? {};
    return {
      district: (p.district ?? p.locality ?? p.city ?? "").slice(0, 120),
      street: (p.street ?? (p.osm_key === "highway" ? p.name : "") ?? "")
        .slice(0, 200),
    };
  }
}

/** Invented places for tests that must not depend on the internet. */
export class FakePlacesProvider implements PlacesProvider {
  search(query: string): Promise<Place[]> {
    return Promise.resolve([{
      title: query,
      subtitle: "Riyadh",
      latitude: 24.69,
      longitude: 46.685,
    }]);
  }
  reverse(): Promise<AddressGuess> {
    return Promise.resolve({ district: "Olaya", street: "Invented Street" });
  }
}

export function placesProvider(env: Env): PlacesProvider {
  return env.PLACES_PROVIDER === "fake" ? new FakePlacesProvider() : new PhotonProvider(env.PHOTON_URL || undefined);
}
