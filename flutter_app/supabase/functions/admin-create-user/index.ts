// Supabase Edge Function: admin-create-user
// Deploy via: supabase functions deploy admin-create-user
// Allows an authenticated Administrator to provision Instructor or Admin accounts
// without exposing service_role keys in the Flutter application.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const allowedOrigin = Deno.env.get('ALLOWED_ORIGIN') ?? '';
const corsHeaders = {
  ...(allowedOrigin ? { 'Access-Control-Allow-Origin': allowedOrigin } : {}),
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: Record<string, unknown>, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      return jsonResponse({ error: 'Server environment is not configured' }, 500);
    }

    const authHeader = req.headers.get('Authorization');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return jsonResponse({ error: 'Missing or invalid Bearer Authorization header' }, 401);
    }

    // 1. Verify caller identity & active admin role using caller's JWT
    const callerClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const {
      data: { user: caller },
      error: callerErr,
    } = await callerClient.auth.getUser();

    if (callerErr || !caller) {
      return jsonResponse({ error: 'Unauthorized' }, 401);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);
    const { data: callerProfile, error: callerProfileErr } = await adminClient
      .from('profiles')
      .select('role, account_status')
      .eq('id', caller.id)
      .single();

    if (
      callerProfileErr ||
      !callerProfile ||
      callerProfile.role !== 'admin' ||
      callerProfile.account_status !== 'active'
    ) {
      return jsonResponse({ error: 'Forbidden: Active administrator role required' }, 403);
    }

    // 2. Parse & strictly validate payload
    let body: Record<string, unknown>;
    try {
      body = await req.json();
    } catch {
      return jsonResponse({ error: 'Invalid JSON request body' }, 400);
    }

    const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
    const password = typeof body.password === 'string' ? body.password : '';
    const fullName = typeof body.fullName === 'string' ? body.fullName.trim() : '';
    const role = typeof body.role === 'string' ? body.role.trim() : '';
    const employeeNumber =
      typeof body.employeeNumber === 'string' ? body.employeeNumber.trim() : '';
    const department =
      typeof body.department === 'string' && body.department.trim().length > 0
        ? body.department.trim()
        : 'Institute of Computing & Engineering';

    if (!EMAIL_REGEX.test(email)) {
      return jsonResponse({ error: 'Valid email address is required' }, 400);
    }
    if (password.length < 8) {
      return jsonResponse({ error: 'Password must be at least 8 characters' }, 400);
    }
    if (fullName.length < 2) {
      return jsonResponse({ error: 'Full name must be at least 2 characters' }, 400);
    }
    if (!['instructor', 'admin'].includes(role)) {
      return jsonResponse({ error: 'Role must be instructor or admin' }, 400);
    }
    if (role === 'instructor' && employeeNumber.length < 2) {
      return jsonResponse({ error: 'Employee number is required for instructor accounts' }, 400);
    }

    // 3. Create auth user (trigger initializes profile with safe 'student' default)
    const { data: created, error: createErr } = await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { full_name: fullName },
    });

    if (createErr || !created.user) {
      return jsonResponse({ error: createErr?.message ?? 'User creation failed' }, 400);
    }

    const newUserId = created.user.id;

    // 4. Promote role & create instructor record with atomic rollback on error
    const { error: profileUpdateErr } = await adminClient
      .from('profiles')
      .update({
        role,
        institutional_id: employeeNumber || null,
      })
      .eq('id', newUserId);

    if (profileUpdateErr) {
      await adminClient.auth.admin.deleteUser(newUserId);
      return jsonResponse({ error: 'Failed to assign privileged role' }, 400);
    }

    if (role === 'instructor') {
      const { error: instructorInsertErr } = await adminClient.from('instructors').insert({
        profile_id: newUserId,
        employee_number: employeeNumber,
        department,
      });

      if (instructorInsertErr) {
        await adminClient.auth.admin.deleteUser(newUserId);
        return jsonResponse({ error: 'Failed to create instructor record (check duplicate employee number)' }, 400);
      }
    }

    return jsonResponse({ userId: newUserId, role }, 201);
  } catch {
    return jsonResponse({ error: 'Internal server error' }, 500);
  }
});
