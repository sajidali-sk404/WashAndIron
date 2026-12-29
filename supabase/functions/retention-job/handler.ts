import type { Db } from "../_shared/db.ts";
import { AppError, fromDb } from "../_shared/errors.ts";

// The file goes first, through the Storage API; the row only after that.
export async function purgeExpiredPhotos(admin: Db): Promise<Response> {
  const { data, error } = await admin.rpc("expired_photos", { p_limit: 100 });
  if (error) throw fromDb(error);
  const photos: { photo_id: string; storage_path: string }[] = data ?? [];
  if (photos.length === 0) return Response.json({ deleted: 0 });

  const removed = await admin.storage.from("item-photos")
    .remove(photos.map((p) => p.storage_path));
  if (removed.error) throw new AppError("storage_error", 502);

  for (const photo of photos) {
    const purged = await admin.rpc("purge_photo", {
      p_photo_id: photo.photo_id,
    });
    if (purged.error) throw fromDb(purged.error);
  }
  return Response.json({ deleted: photos.length });
}
