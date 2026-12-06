import { QriibClient, QriibError } from '@vconnct/devkit';
import './style.css';

const form = document.querySelector('#connection-form');
const submitButton = document.querySelector('#submit-button');
const responseOutput = document.querySelector('#response-output');
const responseCaption = document.querySelector('#response-caption');
const copyButton = document.querySelector('#copy-button');

let lastOutput = '';

function displayOutput(value, { isError = false, caption } = {}) {
  lastOutput = JSON.stringify(value, null, 2);
  responseOutput.textContent = lastOutput;
  responseOutput.classList.toggle('is-error', isError);
  responseCaption.textContent = caption ?? (isError ? 'The request returned an error.' : 'Request completed successfully.');
  copyButton.disabled = false;
}

function setLoading(isLoading) {
  submitButton.disabled = isLoading;
  submitButton.classList.toggle('is-loading', isLoading);
  submitButton.querySelector('span').textContent = isLoading ? 'Requesting…' : 'Fetch past rooms';
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();

  if (!form.reportValidity()) {
    return;
  }

  const formData = new FormData(form);
  const client = new QriibClient({
    project: {
      apiKey: formData.get('projectApiKey'),
      secretKey: formData.get('projectSecret'),
    },
    baseUrl: formData.get('baseUrl'),
  });

  setLoading(true);
  copyButton.disabled = true;

  try {
    const response = await client.rooms.fetchPastRooms({
      project_id: formData.get('projectId'),
      from: 0,
      limit: 10,
      order_by: 'DESC',
    });
    displayOutput(response);
  } catch (error) {
    const payload = error instanceof QriibError
      ? {
          name: error.name,
          message: error.message,
          statusCode: error.statusCode ?? null,
          details: error.details ?? null,
        }
      : {
          name: error instanceof Error ? error.name : 'UnexpectedError',
          message: error instanceof Error ? error.message : String(error),
        };

    displayOutput(payload, { isError: true });
  } finally {
    setLoading(false);
  }
});

copyButton.addEventListener('click', async () => {
  if (!lastOutput) return;

  await navigator.clipboard.writeText(lastOutput);
  copyButton.textContent = 'Copied';
  window.setTimeout(() => {
    copyButton.textContent = 'Copy';
  }, 1600);
});
