"use client";
import { failure, type Result, success } from "@/lib/errors";
import { pickupPhoto } from "@/lib/image";
import { putFile } from "@/lib/api/client";

/** Uploads one photo. A file that already arrived counts as success, so retries are safe. */
export async function uploadPhoto(bucket: "item-photos" | "issue-photos", folder: string, photoId: string, file: File): Promise<Result> {
  const photo = await pickupPhoto(file);
  if (!photo) return failure("bad_image");
  const status = await putFile(bucket, `${folder}/${photoId}.jpg`, new File([photo], `${photoId}.jpg`, { type: "image/jpeg" }));
  if (status !== 200 && status !== 409) return failure("upload_failed");
  return success(null);
}
