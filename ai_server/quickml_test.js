const path = require('path');
const dotenv = require('dotenv');
const fs = require('fs');

dotenv.config({ path: path.join(__dirname, '.env') });

(async () => {
  const { default: fetch } = await import('node-fetch');
  const basicPrompt = 'User: Hello, how are you?';
  const payloads = [
    {
      name: 'vlm_prompt',
      url: `${process.env.CATALYST_API_HOST || 'https://api.catalyst.zoho.in'}/quickml/v1/project/${process.env.CATALYST_PROJECT_ID || '57792000000017001'}/vlm/chat`,
      body: {
        model: process.env.CATALYST_DEFAULT_MODEL || 'VL-Qwen3.6-35B-A3B',
        prompt: basicPrompt,
        system_prompt: 'You are a helpful assistant.',
        max_tokens: 100,
        temperature: 0.7,
        top_k: 50,
        top_p: 0.9,
        stream: false,
        chat_template_kwargs: { enable_thinking: true },
      },
    },
    {
      name: 'vlm_prompt_input_data',
      url: `${process.env.CATALYST_API_HOST || 'https://api.catalyst.zoho.in'}/quickml/v1/project/${process.env.CATALYST_PROJECT_ID || '57792000000017001'}/vlm/chat`,
      body: {
        input_data: {
          prompt: basicPrompt,
          system_prompt: 'You are a helpful assistant.',
          max_tokens: 100,
          temperature: 0.7,
          top_k: 50,
          top_p: 0.9,
          stream: false,
          chat_template_kwargs: { enable_thinking: true },
        },
      },
    },
    {
      name: 'vlm_full_input_data',
      url: `${process.env.CATALYST_API_HOST || 'https://api.catalyst.zoho.in'}/quickml/v1/project/${process.env.CATALYST_PROJECT_ID || '57792000000017001'}/vlm/chat`,
      body: {
        input_data: {
          model: process.env.CATALYST_DEFAULT_MODEL || 'VL-Qwen3.6-35B-A3B',
          prompt: basicPrompt,
          system_prompt: 'You are a helpful assistant.',
          max_tokens: 100,
          temperature: 0.7,
          top_k: 50,
          top_p: 0.9,
          stream: false,
          chat_template_kwargs: { enable_thinking: true },
        },
      },
    },
    {
      name: 'glm_messages',
      url: `${process.env.CATALYST_API_HOST || 'https://api.catalyst.zoho.in'}/quickml/v1/project/${process.env.CATALYST_PROJECT_ID || '57792000000017001'}/glm/chat`,
      body: {
        model: 'GLM-4.7-Flash',
        messages: [
          { role: 'system', content: 'You are a helpful assistant.' },
          { role: 'user', content: 'Hello, how are you?' },
        ],
        max_tokens: 100,
        temperature: 0.7,
        stream: false,
        chat_template_kwargs: { enable_thinking: false },
      },
    },
    {
      name: 'glm_input_data',
      url: `${process.env.CATALYST_API_HOST || 'https://api.catalyst.zoho.in'}/quickml/v1/project/${process.env.CATALYST_PROJECT_ID || '57792000000017001'}/glm/chat`,
      body: {
        input_data: {
          model: 'GLM-4.7-Flash',
          messages: [
            { role: 'system', content: 'You are a helpful assistant.' },
            { role: 'user', content: 'Hello, how are you?' },
          ],
          max_tokens: 100,
          temperature: 0.7,
          stream: false,
          chat_template_kwargs: { enable_thinking: false },
        },
      },
    },
  ];

  for (const payload of payloads) {
    for (const authHeader of ['Bearer', 'Zoho-oauthtoken']) {
      const headers = {
        'Content-Type': 'application/json',
        Authorization: `${authHeader} ${process.env.CATALYST_API_TOKEN}`,
        'CATALYST-ORG': process.env.CATALYST_ORG,
      };

      console.log(`\n=== TEST ${payload.name} using ${authHeader} ===`);
      try {
        const res = await fetch(payload.url, {
          method: 'POST',
          headers,
          body: JSON.stringify(payload.body),
        });
        const text = await res.text();
        console.log('url', payload.url);
        console.log('status', res.status);
        console.log('body', text);
      } catch (err) {
        console.error('ERROR', err.message || err);
      }
    }
  }
})();
