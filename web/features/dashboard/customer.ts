import "server-only";
import { read } from "@/lib/api/server";

export async function getCustomer(id: string) {
  const [person] = await read<{ full_name: string | null; phone: string | null }[]>("names_of", { ids: [id] });
  return person ?? null;
}
